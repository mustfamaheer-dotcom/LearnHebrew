import { Response } from 'express';

export interface PublicCacheOptions {
  maxAge?: number;
  sMaxAge?: number;
  staleWhileRevalidate?: number;
}

/**
 * Sets browser and Vercel Edge CDN caching headers for safe, public GET responses.
 * Explicitly sets `Vercel-CDN-Cache-Control` and `CDN-Cache-Control` so Vercel's
 * Edge Network serves cached responses with stale-while-revalidate instead of
 * forcing every cache expiry through a blocking serverless origin call.
 */
export function setPublicCacheHeaders(
  res: Response,
  options: PublicCacheOptions = {}
): void {
  const maxAge = options.maxAge ?? 120;
  const sMaxAge = options.sMaxAge ?? 300;
  const swr = options.staleWhileRevalidate ?? 600;

  res.setHeader(
    'Cache-Control',
    `public, max-age=${maxAge}, s-maxage=${sMaxAge}, stale-while-revalidate=${swr}`
  );
  res.setHeader(
    'CDN-Cache-Control',
    `public, s-maxage=${sMaxAge}, stale-while-revalidate=${swr}`
  );
  res.setHeader(
    'Vercel-CDN-Cache-Control',
    `public, s-maxage=${sMaxAge}, stale-while-revalidate=${swr}`
  );
}
