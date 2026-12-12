/**
 * Express Application Setup
 * ZealChat Backend - Self-Hosted Version
 */

import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import * as admin from 'firebase-admin';

// Initialize Firebase Admin first
if (!admin.apps.length) {
  // Check if running with Application Default Credentials or environment variables
  if (process.env.FIREBASE_PROJECT_ID && process.env.FIREBASE_PRIVATE_KEY && process.env.FIREBASE_CLIENT_EMAIL) {
    const privateKey = process.env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n');
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        privateKey: privateKey,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
      }),
    });
    console.log('✅ Firebase initialized with environment credentials');
  } else {
    admin.initializeApp();
    console.log('✅ Firebase initialized with default credentials');
  }
}

// Import routes (will create these progressively)
import billPaymentRoutes from './routes/billPayments';
import billPaymentCallableRoutes from './routes/billPaymentsCallable';
import pinRoutes from './routes/pin';
import adminRoutes from './routes/admin';
import transferRoutes from './routes/transfer';
import walletRoutes from './routes/wallet';
import zealPointsRoutes from './routes/zealPoints';
import callsRoutes from './routes/calls';
import checkoutRoutes from './routes/checkout';
import notificationsRoutes from './routes/notifications';
import customerRoutes from './routes/customer';
import webhookRoutes from './routes/webhooks';

// Import middleware
import { authenticateToken } from './middleware/auth';
import { errorHandler } from './middleware/errorHandler';

// Create Express app
const app = express();

// Security middleware
app.use(helmet());
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(',') || '*',
  credentials: true,
}));

// Logging
app.use(morgan('combined'));

// Body parsing
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Health check
app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    service: 'zealchat-backend',
    node: process.version,
  });
});

// API v1 routes (all require authentication)
app.use('/api/v1/bills', authenticateToken, billPaymentRoutes);
app.use('/api/v1/billpayments-callable', authenticateToken, billPaymentCallableRoutes);
app.use('/api/v1/pin', authenticateToken, pinRoutes);
app.use('/api/v1/admin', authenticateToken, adminRoutes);
app.use('/api/v1/transfer', authenticateToken, transferRoutes);
app.use('/api/v1/wallet', authenticateToken, walletRoutes);
app.use('/api/v1/zealpoints', authenticateToken, zealPointsRoutes);
app.use('/api/v1/calls', authenticateToken, callsRoutes);
app.use('/api/v1/checkout', authenticateToken, checkoutRoutes);
app.use('/api/v1/notifications', authenticateToken, notificationsRoutes);
app.use('/api/v1/customer', authenticateToken, customerRoutes);

// Webhooks (no auth required - validated internally)
app.use('/webhooks', webhookRoutes);

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: {
      code: 'NOT_FOUND',
      message: `Route ${req.method} ${req.path} not found`,
    },
  });
});

// Error handler
app.use(errorHandler);

export default app;
