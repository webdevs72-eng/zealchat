/**
 * Admin Authentication Middleware
 * Verifies user is an admin
 */

import { Response, NextFunction } from 'express';
import { AuthRequest } from './auth';
import { db } from '../config/firebase';

/**
 * Middleware to verify user is an admin
 * Must be used AFTER verifyAuth middleware
 */
export async function verifyAdmin(
  req: AuthRequest,
  res: Response,
  next: NextFunction
): Promise<void> {
  try {
    if (!req.user) {
      res.status(401).json({
        error: 'Unauthorized',
        message: 'Authentication required',
      });
      return;
    }

    // Check if user is admin in Firestore
    const userDoc = await db.collection('users').doc(req.user.uid).get();

    if (!userDoc.exists) {
      res.status(403).json({
        error: 'Forbidden',
        message: 'User not found',
      });
      return;
    }

    const userData = userDoc.data();

    if (!userData?.is_admin && !userData?.isAdmin) {
      res.status(403).json({
        error: 'Forbidden',
        message: 'Admin access required',
      });
      return;
    }

    // User is admin, continue
    next();
  } catch (error: any) {
    console.error('Admin verification error:', error);
    res.status(500).json({
      error: 'Internal Server Error',
      message: 'Failed to verify admin status',
      details: error.message,
    });
  }
}
