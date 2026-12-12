/**
 * Shared types for callable functions
 * These replace the firebase-functions types
 */

export interface CallableContext {
  auth?: {
    uid: string;
    token: any;
  };
  rawRequest?: any;
}

export class HttpsError extends Error {
  constructor(
    public code: string,
    message: string,
    public details?: any
  ) {
    super(message);
    this.name = 'HttpsError';
  }
}
