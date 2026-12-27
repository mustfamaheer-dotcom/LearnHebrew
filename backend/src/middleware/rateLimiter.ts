import type { Request, Response, NextFunction } from 'express';
import rateLimit, { MemoryStore } from 'express-rate-limit';
import type { Store, Options, ClientRateLimitInfo } from 'express-rate-limit';
import { redis, getIsRedisReady } from '../lib/cache';

/**
 * Extract the real client IP safely behind Cloudflare / Vercel reverse proxies.
 * Prioritizes platform-injected headers that cannot be spoofed by end clients.
 */
export function getClientIp(req: Request): string {
  const cfIp = req.headers['cf-connecting-ip'];
  if (typeof cfIp === 'string' && cfIp.trim()) return cfIp.trim();

  const vercelIp = req.headers['x-vercel-forwarded-for'];
  if (typeof vercelIp === 'string' && vercelIp.trim()) {
    return vercelIp.split(',')[0].trim();
  }

  const realIp = req.headers['x-real-ip'];
  if (typeof realIp === 'string' && realIp.trim()) return realIp.trim();

  const xff = req.headers['x-forwarded-for'];
  if (typeof xff === 'string' && xff.trim()) {
    return xff.split(',')[0].trim();
  }

  return req.ip || req.socket?.remoteAddress || 'unknown';
}

function isTrustedCronRequest(req: Request): boolean {
  if (req.headers['x-vercel-cron']) return true;
  const cronSecret = process.env.CRON_SECRET;
  if (cronSecret && req.headers.authorization === `Bearer ${cronSecret}`) return true;
  return false;
}

/**
 * Known HTTP flood, load-testing, and vulnerability-scanner User-Agents.
 * Blocked immediately before body parsing, compression, or database access.
 */
const BLOCKED_FLOOD_UA_REGEX =
  /\b(h2load|nghttp2|wrk|apachebench|siege|vegeta|locust|bombardier|gobuster|ffuf|nikto|sqlmap|masscan|zgrab|nuclei)\b|^(ab|hey|k6|oha|plow)\//i;

/**
 * Early anti-flood guard middleware.
 * Immediately terminates automated load-test / HTTP/2 flood tools and unsafe HTTP methods.
 */
export function antiFloodGuard(req: Request, res: Response, next: NextFunction): void {
  if (req.method === 'TRACE' || req.method === 'TRACK') {
    res.setHeader('Connection', 'close');
    res.status(405).json({ error: 'Method not allowed' });
    return;
  }

  if (req.method === 'OPTIONS' || isTrustedCronRequest(req)) {
    next();
    return;
  }

  const allowDevBenchmark =
    process.env.NODE_ENV !== 'production' && req.headers['x-benchmark'] === 'true';

  if (!allowDevBenchmark) {
    const ua = String(req.headers['user-agent'] || '');
    if (ua && BLOCKED_FLOOD_UA_REGEX.test(ua)) {
      res.setHeader('Connection', 'close');
      res.status(403).json({
        error: 'Automated load testing and flood traffic are not permitted.',
      });
      return;
    }
  }

  next();
}

/**
 * Resilient Redis Store adapter for Express Rate Limit
 * When Redis is connected (via REDIS_URL), hit counters are synchronized across
 * all Vercel serverless containers. When disconnected or unavailable, seamlessly
 * falls back to the local MemoryStore with zero errors.
 */
class ResilientRedisStore implements Store {
  prefix: string;
  localKeys?: boolean = false;
  private windowMs: number = 15 * 60 * 1000;
  private fallbackStore: MemoryStore;

  constructor(prefix: string) {
    this.prefix = prefix;
    this.fallbackStore = new MemoryStore();
  }

  init(options: Options): void {
    this.windowMs = options.windowMs;
    this.fallbackStore.init(options);
  }

  async increment(key: string): Promise<ClientRateLimitInfo> {
    if (getIsRedisReady()) {
      try {
        const fullKey = `rl:${this.prefix}:${key}`;
        const redisOp = async () => {
          const p = redis.pipeline();
          p.incr(fullKey);
          p.pttl(fullKey);
          const results = await p.exec();

          const totalHits = Number(results?.[0]?.[1]) || 1;
          let ttl = Number(results?.[1]?.[1]);

          if (ttl < 0) {
            // Fire-and-forget non-blocking pexpire to eliminate second sequential network roundtrip
            redis.pexpire(fullKey, this.windowMs).catch(() => {});
            ttl = this.windowMs;
          }

          return {
            totalHits,
            resetTime: new Date(Date.now() + Math.max(0, ttl)),
          };
        };

        let timer: ReturnType<typeof setTimeout> | undefined;
        const timeout = new Promise<never>((_, reject) => {
          timer = setTimeout(() => reject(new Error('Redis timeout')), 50);
        });

        try {
          return await Promise.race([redisOp(), timeout]);
        } finally {
          if (timer) clearTimeout(timer);
        }
      } catch {
        // Fallback to memory store on any Redis failure or timeout
      }
    }

    return this.fallbackStore.increment(key);
  }

  async decrement(key: string): Promise<void> {
    if (getIsRedisReady()) {
      try {
        const fullKey = `rl:${this.prefix}:${key}`;
        await redis.decr(fullKey);
        return;
      } catch {
        // Fallback
      }
    }
    return this.fallbackStore.decrement(key);
  }

  async resetKey(key: string): Promise<void> {
    if (getIsRedisReady()) {
      try {
        const fullKey = `rl:${this.prefix}:${key}`;
        await redis.del(fullKey);
        return;
      } catch {
        // Fallback
      }
    }
    return this.fallbackStore.resetKey(key);
  }

  async resetAll(): Promise<void> {
    return this.fallbackStore.resetAll();
  }
}

/**
 * Short-window burst rate limiter (global, all routes including /, /health, 404s).
 * Stops high-concurrency HTTP/2 floods (e.g. h2load) within milliseconds.
 * Allows 60 requests per 10 seconds per IP — plenty for normal SPA page loads.
 */
export const burstLimiter = rateLimit({
  windowMs: 10 * 1000, // 10 seconds
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  validate: false,
  keyGenerator: (req) => getClientIp(req),
  // Per-container 10s flood guard stays in memory to avoid an extra Redis RTT on every API call
  store: new MemoryStore(),
  skip: (req) => {
    if (req.method === 'OPTIONS' || isTrustedCronRequest(req)) return true;
    return process.env.NODE_ENV !== 'production' && req.headers['x-benchmark'] === 'true';
  },
  message: {
    error: 'Too many concurrent requests. Please slow down and try again shortly.',
  },
});

/**
 * Strict rate limiter for sensitive authentication endpoints (e.g. /login, /register, /forgot-password)
 * Enforces a maximum of 10 attempts per 15-minute window per IP.
 */
export const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 10, // 10 attempts per 15 min per IP to prevent credential brute-forcing
  standardHeaders: true,
  legacyHeaders: false,
  validate: false,
  keyGenerator: (req) => getClientIp(req),
  store: new ResilientRedisStore('auth'),
  skip: (req) => req.method === 'OPTIONS',
  message: {
    error: 'Too many authentication attempts. For your security, this IP is temporarily restricted. Please try again in 15 minutes.',
  },
  skipSuccessfulRequests: true, // Only count failed attempts
});

/**
 * Global API rate limiter for standard platform requests
 * Enforces a maximum of 300 requests per 15-minute window per IP.
 */
export const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 300,
  standardHeaders: true,
  legacyHeaders: false,
  validate: false,
  keyGenerator: (req) => getClientIp(req),
  store: new ResilientRedisStore('api'),
  skip: (req) => {
    // OPTIONS preflight requests and trusted cron jobs must never be rate-limited
    if (req.method === 'OPTIONS' || isTrustedCronRequest(req)) return true;
    // Allow load testing / benchmark runs in development mode
    return process.env.NODE_ENV !== 'production' && req.headers['x-benchmark'] === 'true';
  },
  message: {
    error: 'Too many requests from this client. Please slow down.',
  },
});

/**
 * Strict rate limiter for public placement test submissions and checks
 * Prevents automated spam submissions, DB resource exhaustion, and scraping (max 20 requests per 15 minutes)
 */
export const placementTestLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
  validate: false,
  keyGenerator: (req) => getClientIp(req),
  store: new ResilientRedisStore('placement'),
  skip: (req) => req.method === 'OPTIONS',
  message: {
    error: 'Too many test requests from this network. Please wait a few minutes before trying again.',
  },
});

