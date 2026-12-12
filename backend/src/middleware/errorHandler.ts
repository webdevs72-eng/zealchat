/**
 * Global Error Handler Middleware
 */

import { Request, Response, NextFunction } from 'express';

export interface ApiError extends Error {
  statusCode?: number;
  code?: string;
}

export function errorHandler(
  err: ApiError,
  req: Request,
  res: Response,
  next: NextFunction
) {
  const statusCode = err.statusCode || 500;
  const message = err.message || 'Internal Server Error';
  const code = err.code || 'INTERNAL_ERROR';

  console.error('Error:', {
    statusCode,
    code,
    message,
    stack: err.stack,
    path: req.path,
    method: req.method,
  });

  res.status(statusCode).json({
    success: false,
    error: {
      code,
      message,
    },
  });
}

export class AuthenticationError extends Error implements ApiError {
  statusCode = 401;
  code = 'UNAUTHENTICATED';

  constructor(message: string = 'Authentication required') {
    super(message);
    this.name = 'AuthenticationError';
  }
}

export class UnauthorizedError extends Error implements ApiError {
  statusCode = 403;
  code = 'UNAUTHORIZED';

  constructor(message: string = 'Insufficient permissions') {
    super(message);
    this.name = 'UnauthorizedError';
  }
}

export class ValidationError extends Error implements ApiError {
  statusCode = 400;
  code = 'INVALID_ARGUMENT';

  constructor(message: string = 'Invalid request data') {
    super(message);
    this.name = 'ValidationError';
  }
}

export class NotFoundError extends Error implements ApiError {
  statusCode = 404;
  code = 'NOT_FOUND';

  constructor(message: string = 'Resource not found') {
    super(message);
    this.name = 'NotFoundError';
  }
}
