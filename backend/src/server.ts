/**
 * Server Entry Point
 * ZealChat Backend - Self-Hosted Version
 */

import dotenv from 'dotenv';
import app from './app';

// Load environment variables
dotenv.config();

const PORT = process.env.PORT || 3000;
const HOST = process.env.HOST || '0.0.0.0';

// Start server
app.listen(PORT, () => {
  console.log(`🚀 ZealChat Backend running on ${HOST}:${PORT}`);
  console.log(`📊 Health check: http://${HOST}:${PORT}/health`);
  console.log(`🔗 API base URL: http://${HOST}:${PORT}/api/v1`);
  console.log(`📡 Webhooks: http://${HOST}:${PORT}/webhooks`);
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
