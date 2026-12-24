import { Request, Response, NextFunction, RequestHandler } from 'express';

/**
 * Wraps async Express 4 route/controller handlers so rejected promises
 * forward cleanly to `errorHandler` instead of hanging until gateway timeout.
 */
export function asyncHandler<T extends Request = Request>(
  fn: (req: T, res: Response, next: NextFunction) => Promise<unknown>
): RequestHandler {
  return (req, res, next) => {
    Promise.resolve(fn(req as T, res, next)).catch(next);
  };
}
