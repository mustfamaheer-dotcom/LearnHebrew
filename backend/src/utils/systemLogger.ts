import { prisma } from '../config/database';
import { LogLevel, LogCategory } from '@prisma/client';

export interface LogSystemEventParams {
  level: LogLevel;
  category: LogCategory;
  message: string;
  statusCode?: number;
  method?: string;
  path?: string;
  durationMs?: number;
  userId?: string;
  ipAddress?: string;
  userAgent?: string;
  errorClass?: string;
  stack?: string;
  meta?: Record<string, any>;
}

const MAX_IN_FLIGHT_LOGS = 5;
let inFlightLogs = 0;

/**
 * Robust async system logger.
 * Never throws exceptions or interrupts critical business flows.
 * Caps concurrent DB writes per container so bursts never starve the
 * serverless PostgreSQL connection pool.
 */
export async function logSystemEvent(params: LogSystemEventParams): Promise<void> {
  if (inFlightLogs >= MAX_IN_FLIGHT_LOGS) {
    console.warn('[SystemLogger Dropped: pool protection]', params.level, params.message.substring(0, 200));
    return;
  }

  inFlightLogs += 1;
  try {
    const safePath = params.path ? params.path.substring(0, 500) : undefined;
    const safeUserAgent = params.userAgent ? params.userAgent.substring(0, 500) : undefined;
    const safeErrorClass = params.errorClass ? params.errorClass.substring(0, 200) : undefined;
    const safeStack = params.stack ? params.stack.substring(0, 3000) : undefined;
    const safeMessage = params.message.substring(0, 1000);

    await prisma.systemLog.create({
      data: {
        level: params.level,
        category: params.category,
        message: safeMessage,
        statusCode: params.statusCode,
        method: params.method,
        path: safePath,
        durationMs: params.durationMs,
        userId: params.userId,
        ipAddress: params.ipAddress,
        userAgent: safeUserAgent,
        errorClass: safeErrorClass,
        stack: safeStack,
        metaJson: params.meta ?? undefined,
      },
    });
  } catch (err: any) {
    // If it's a foreign key constraint on userId (e.g. user was deleted), retry without userId
    if (params.userId && err?.code === 'P2003') {
      try {
        await prisma.systemLog.create({
          data: {
            level: params.level,
            category: params.category,
            message: params.message.substring(0, 1000),
            statusCode: params.statusCode,
            method: params.method,
            path: params.path ? params.path.substring(0, 500) : undefined,
            durationMs: params.durationMs,
            ipAddress: params.ipAddress,
            userAgent: params.userAgent ? params.userAgent.substring(0, 500) : undefined,
            errorClass: params.errorClass ? params.errorClass.substring(0, 200) : undefined,
            stack: params.stack ? params.stack.substring(0, 3000) : undefined,
            metaJson: params.meta ?? undefined,
          },
        });
        return;
      } catch {
        // Fallback silently
      }
    }
    // Fail-safe: Fallback to process console without disrupting execution
    console.error('[SystemLogger Failed to write log]', err?.message || err);
  } finally {
    inFlightLogs = Math.max(0, inFlightLogs - 1);
  }
}

