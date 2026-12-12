# Payscribe API Test Server

Simple Node.js proxy server to test Payscribe API without CORS issues.

## Quick Start

```bash
# 1. Install dependencies
cd test-server
npm install

# 2. Start server
npm start

# 3. Open browser
# Navigate to: http://localhost:3000
```

## What It Does

- **Proxies requests** from your browser to Payscribe API
- **Bypasses CORS** restrictions
- **Logs all requests/responses** to console
- **Serves the test HTML** at http://localhost:3000

## Endpoints

- `GET /` - Test HTML page
- `GET /api/health` - Health check
- `POST /api/payscribe/*` - Proxy to Payscribe API

## Configuration

Default API key is in `server.js`:
```javascript
let API_KEY = 'pk_test_a7e068770a0e93d810d5197e6e615f3e';
```

You can override it per-request via the UI.

## Testing Flow

```
Browser (HTML) → Node.js Server (localhost:3000) → Payscribe API
                    ↓ (logs everything)
                 Console
```

## Console Output

The server logs:
- Every request (URL, payload)
- Every response (status, data)
- Errors with full details

Perfect for debugging!
