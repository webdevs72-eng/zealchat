/**
 * Authentication Middleware
 * Verifies Firebase ID tokens from Flutter app
 */

import { Request, Response, NextFunction } from 'express';
import * as admin from 'firebase-admin';

export interface AuthRequest extends Request {
  user?: {
    uid: string;
    email?: string;
    phoneNumber?: string;
    emailVerified?: boolean;
    [key: string]: any;
  };
}

/**
 * Main authentication middleware (alias for verifyAuth)
 * Use this in app.ts route declarations
 */
export const authenticateToken = verifyAuth;

/**
 * Middleware to verify Firebase ID token
 * Expects Authorization header: "Bearer <firebase-id-token>"
 */
export async function verifyAuth(
  req: AuthRequest,
  res: Response,
  next: NextFunction
): Promise<void> {
  try {
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      res.status(401).json({
        error: 'Unauthorized',
        message: 'Missing or invalid Authorization header',
      });
      return;
    }

    const token = authHeader.split('Bearer ')[1];

    if (!token) {
      res.status(401).json({
        error: 'Unauthorized',
        message: 'No token provided',
      });
      return;
    }

    // Verify token with Firebase
    const decodedToken = await admin.auth().verifyIdToken(token);
    
    // Attach user info to request
    req.user = {
      uid: decodedToken.uid,
      email: decodedToken.email,
      phoneNumber: decodedToken.phone_number,
      emailVerified: decodedToken.email_verified,
      ...decodedToken,
    };

    next();
  } catch (error: any) {
    console.error('Auth verification error:', error);
    res.status(401).json({
      error: 'Unauthorized',
      message: 'Invalid or expired token',
      details: error.message,
    });
  }
}

/**
 * Optional auth - continues even if no token provided
 */
export async function optionalAuth(
  req: AuthRequest,
  res: Response,
  next: NextFunction
): Promise<void> {
  try {
    const authHeader = req.headers.authorization;

    if (authHeader && authHeader.startsWith('Bearer ')) {
      const token = authHeader.split('Bearer ')[1];
      const decodedToken = await admin.auth().verifyIdToken(token);
      req.user = {
        uid: decodedToken.uid,
        email: decodedToken.email,
        phoneNumber: decodedToken.phone_number,
        emailVerified: decodedToken.email_verified,
        ...decodedToken,
      };
    }

    next();
  } catch (error) {
    // Continue without auth
    next();
  }
}
