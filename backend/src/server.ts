/**
 * Server Entry Point
 * ZealChat Backend - Self-Hosted Version
 */

import dotenv from 'dotenv';
import app from './app';
import { initializeFirestoreListeners } from './triggers/firestoreListeners';

// Load environment variables
dotenv.config();

const PORT = parseInt(process.env.PORT || '3000', 10);
const HOST = process.env.HOST || '0.0.0.0';

// Start server
const server = app.listen(PORT, HOST, () => {
  console.log(`🚀 ZealChat Backend running on ${HOST}:${PORT}`);
  console.log(`📊 Health check: http://${HOST}:${PORT}/health`);
  console.log(`🔗 API base URL: http://${HOST}:${PORT}/api/v1`);
  console.log(`📡 Webhooks: http://${HOST}:${PORT}/webhooks`);
  console.log(`🔧 Environment: ${process.env.NODE_ENV || 'development'}`);
  
  // Initialize Firestore listeners (replaces Firebase Cloud Functions triggers)
  console.log('');
  initializeFirestoreListeners();
  console.log('');
  console.log('🎉 Server fully initialized and ready!');
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM signal received: closing HTTP server');
  process.exit(0);
});

process.on('SIGINT', () => {
  console.log('SIGINT signal received: closing HTTP server');
  process.exit(0);
});
