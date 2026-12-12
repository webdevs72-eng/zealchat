/**
 * ZealChat Backend Server
 * Migrated from Firebase Cloud Functions to Express
 * Supports deployment on Railway, Render, or self-hosted VPS
 */

import express, { Application, Request, Response, NextFunction } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import dotenv from 'dotenv';
import { initializeFirebase } from './config/firebase';

// Import route modules
import billPaymentRoutes from './routes/billPayments';
import callRoutes from './routes/calls';
import adminRoutes from './routes/admin';
import walletRoutes from './routes/wallet';
import pinRoutes from './routes/pin';
import webhookRoutes from './routes/webhooks';
import notificationRoutes from './routes/notifications';
import zealPointsRoutes from './routes/zealPoints';
import transferRoutes from './routes/transfer';
import checkoutRoutes from './routes/checkout';
import triggerRoutes from './routes/triggers';

// Load environment variables
dotenv.config();

// Initialize Firebase Admin
initializeFirebase();

// Create Express app
const app: Application = express();
const PORT = process.env.PORT || 3000;

// ============================================================================
// MIDDLEWARE
// ============================================================================

// Security headers
app.use(helmet());

// CORS - Allow Flutter app to call API
app.use(cors({
  origin: process.env.CORS_ORIGIN || '*', // In production, set to your Flutter app domain
  credentials: true,
}));

// Body parsing
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Logging
if (process.env.NODE_ENV === 'production') {
  app.use(morgan('combined'));
} else {
  app.use(morgan('dev'));
}

// Request timestamp
app.use((req: Request, res: Response, next: NextFunction) => {
  req.requestTime = Date.now();
  next();
});

// ============================================================================
// ROUTES
// ============================================================================

// Health check
app.get('/', (req: Request, res: Response) => {
  res.json({
    status: 'online',
    service: 'ZealChat Backend',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
  });
});

app.get('/health', (req: Request, res: Response) => {
  res.json({ 
    status: 'healthy',
    timestamp: Date.now(),
    memory: process.memoryUsage(),
  });
});

// API Routes
app.use('/api/bill-payments', billPaymentRoutes);
app.use('/api/calls', callRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/wallet', walletRoutes);
app.use('/api/pin', pinRoutes);
app.use('/api/webhooks', webhookRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/zealpoints', zealPointsRoutes);
app.use('/api/transfer', transferRoutes);
app.use('/api/checkout', checkoutRoutes);
app.use('/api/triggers', triggerRoutes); // Replacement for Firestore triggers

// ============================================================================
// ERROR HANDLING
// ============================================================================

// 404 handler
app.use((req: Request, res: Response) => {
  res.status(404).json({
    error: 'Not Found',
    message: `Route ${req.method} ${req.path} not found`,
    availableRoutes: [
      '/api/bill-payments',
      '/api/calls',
      '/api/admin',
      '/api/wallet',
      '/api/pin',
      '/api/webhooks',
      '/api/notifications',
      '/api/zealpoints',
      '/api/transfer',
      '/api/checkout',
      '/api/triggers',
    ],
  });
});

// Global error handler
app.use((err: any, req: Request, res: Response, next: NextFunction) => {
  console.error('═══════════════════════════════════════════════════════════');
  console.error('ERROR:', err);
  console.error('═══════════════════════════════════════════════════════════');

  const statusCode = err.statusCode || err.status || 500;
  const message = err.message || 'Internal Server Error';

  res.status(statusCode).json({
    error: err.name || 'Error',
    message,
    ...(process.env.NODE_ENV === 'development' && { stack: err.stack }),
  });
});

// ============================================================================
// START SERVER
// ============================================================================

app.listen(PORT, () => {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('🚀 ZealChat Backend Server Started');
  console.log('═══════════════════════════════════════════════════════════');
  console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
  console.log(`Port: ${PORT}`);
  console.log(`Firebase Project: ${process.env.FIREBASE_PROJECT_ID}`);
  console.log(`Time: ${new Date().toISOString()}`);
  console.log('═══════════════════════════════════════════════════════════');
  console.log('Available Routes:');
  console.log('  GET  /                        - Service info');
  console.log('  GET  /health                  - Health check');
  console.log('  POST /api/bill-payments/*     - Bill payment operations');
  console.log('  POST /api/calls/*             - Call system operations');
  console.log('  POST /api/admin/*             - Admin operations');
  console.log('  POST /api/wallet/*            - Wallet operations');
  console.log('  POST /api/pin/*               - PIN management');
  console.log('  POST /api/webhooks/*          - External webhooks');
  console.log('  POST /api/notifications/*     - Notification operations');
  console.log('  POST /api/zealpoints/*        - ZealPoints operations');
  console.log('  POST /api/transfer/*          - Transfer operations');
  console.log('  POST /api/checkout/*          - Checkout operations');
  console.log('  POST /api/triggers/*          - Firestore trigger replacements');
  console.log('═══════════════════════════════════════════════════════════');
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM received, shutting down gracefully...');
  process.exit(0);
});

process.on('SIGINT', () => {
  console.log('SIGINT received, shutting down gracefully...');
  process.exit(0);
});

// Augment Express Request type
declare global {
  namespace Express {
    interface Request {
      requestTime?: number;
      user?: any;
    }
  }
}

export default app;
