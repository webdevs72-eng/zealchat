/**
 * Simple Test Server for Payscribe API
 * Bypasses CORS restrictions
 * 
 * Usage:
 * 1. npm install
 * 2. node server.js
 * 3. Open http://localhost:3000 in browser
 */

const express = require('express');
const axios = require('axios');
const cors = require('cors');
const path = require('path');
const crypto = require('crypto');

const app = express();
const PORT = 3000;

// Enable CORS for browser requests
app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, '..')));

// Payscribe API configuration
// From official documentation
const PAYSCRIBE_TEST_URL = 'https://sandbox.payscribe.ng/api/v1';
const PAYSCRIBE_LIVE_URL = 'https://api.payscribe.ng/api/v1';

// MOCK MODE - Set to true to test without real API
// Set to false to use real Payscribe sandbox
const MOCK_MODE = false;

// Mock responses for testing
const mockResponses = {
    'airtime/purchase': {
        status: 'success',
        statusCode: 200,
        message: 'Airtime purchase successful (MOCK)',
        reference: 'MOCK_REF_' + Date.now(),
        data: {
            transaction_id: 'TXN_MOCK_' + Date.now(),
            phone: null, // Will be filled from request
            amount: null,
            network: null
        }
    },
    'data/purchase': {
        status: 'success',
        statusCode: 200,
        message: 'Data purchase successful (MOCK)',
        reference: 'MOCK_REF_' + Date.now()
    },
    'electricity/purchase': {
        status: 'success',
        statusCode: 200,
        message: 'Electricity purchase successful (MOCK)',
        reference: 'MOCK_REF_' + Date.now(),
        data: {
            token: '1234-5678-9012-3456'
        }
    },
    'electricity/validate': {
        status: 'success',
        statusCode: 200,
        message: 'Meter validated (MOCK)',
        data: {
            customer_name: 'John Doe (Test Customer)',
            meter_number: null
        }
    },
    'tv/purchase': {
        status: 'success',
        statusCode: 200,
        message: 'TV subscription successful (MOCK)',
        reference: 'MOCK_REF_' + Date.now()
    },
    'tv/validate': {
        status: 'success',
        statusCode: 200,
        message: 'Smartcard validated (MOCK)',
        data: {
            customer_name: 'Jane Smith (Test Customer)',
            smartcard_number: null
        }
    }
};

// API Key (default test key - can be overridden via request)
let API_KEY = 'pk_test_a7e068770a0e93d810d5197e6e615f3e';

/**
 * Generate Payscribe Request Signature
 * According to Payscribe docs: When IP whitelisting isn't possible,
 * enable request signing in Settings > API Keys > Request Signing
 * 
 * Required headers:
 * - X-Payscribe-Timestamp: Unix timestamp (seconds)
 * - X-Payscribe-Nonce: Random string (16-64 chars)
 * - X-Payscribe-Signature: HMAC-SHA256 signature
 * 
 * String to sign format (5 lines joined with \n):
 * {timestamp}\n
 * {nonce}\n
 * {HTTP_METHOD}\n
 * {/path/and?query}\n
 * {sha256_of_body}
 */
function generateRequestSignature(signingSecret, timestamp, nonce, method, pathAndQuery, bodyString) {
    // 1. Calculate SHA-256 of request body
    const bodyHash = crypto
        .createHash('sha256')
        .update(bodyString)
        .digest('hex')
        .toLowerCase();
    
    // 2. Build the string to sign (5 lines with \n)
    const stringToSign = [
        timestamp,
        nonce,
        method.toUpperCase(),
        pathAndQuery,
        bodyHash
    ].join('\n');
    
    console.log('📝 String to sign:\n' + stringToSign);
    
    // 3. Create HMAC-SHA256 signature
    const signature = crypto
        .createHmac('sha256', signingSecret)
        .update(stringToSign)
        .digest('hex')
        .toLowerCase();
    
    return signature;
}

/**
 * Generate random nonce (16-64 characters)
 */
function generateNonce() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
    const length = 32; // Use 32 characters
    let nonce = '';
    for (let i = 0; i < length; i++) {
        nonce += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    return nonce;
}

// Proxy endpoint for all Payscribe requests
app.post('/api/payscribe/*', async (req, res) => {
    try {
        const endpoint = req.params[0];
        const { environment, apiKey, ...payload } = req.body;
        
        console.log('\n=== Payscribe API Request ===');
        console.log('Endpoint:', endpoint);
        console.log('Environment:', environment);
        console.log('Payload:', JSON.stringify(payload, null, 2));
        
        // MOCK MODE - Return fake responses for testing
        if (MOCK_MODE) {
            console.log('⚠️  MOCK MODE ENABLED - Using fake responses');
            
            // Simulate API delay
            await new Promise(resolve => setTimeout(resolve, 1000));
            
            const mockResponse = mockResponses[endpoint] || {
                status: 'success',
                statusCode: 200,
                message: 'Mock response (no specific mock defined)',
                reference: 'MOCK_REF_' + Date.now()
            };
            
            // Fill in request data
            const response = JSON.parse(JSON.stringify(mockResponse));
            if (response.data) {
                Object.keys(payload).forEach(key => {
                    if (response.data.hasOwnProperty(key)) {
                        response.data[key] = payload[key];
                    }
                });
            }
            
            console.log('✅ Mock Response:', JSON.stringify(response, null, 2));
            
            return res.json({
                success: true,
                httpStatus: 200,
                statusText: 'OK',
                data: response,
                timestamp: new Date().toISOString(),
                mock: true
            });
        }
        
        // REAL API MODE
        const key = apiKey || API_KEY;
        const baseUrl = environment === 'live' ? PAYSCRIBE_LIVE_URL : PAYSCRIBE_TEST_URL;
        const url = `${baseUrl}/${endpoint}`;
        
        console.log('URL:', url);
        console.log('API Key:', key.substring(0, 15) + '...');
        
        // Extract signing secret from request (pss_live_... or pss_test_...)
        const signingSecret = req.body.signingSecret || process.env.PAYSCRIBE_SIGNING_SECRET;
        
        // Build request body string
        const bodyString = JSON.stringify(payload);
        
        // Build headers
        const headers = {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${key}`,
            'Accept': 'application/json'
        };
        
        // Add request signing if signing secret is provided
        if (signingSecret) {
            // Generate timestamp (Unix seconds)
            const timestamp = Math.floor(Date.now() / 1000).toString();
            
            // Generate random nonce
            const nonce = generateNonce();
            
            // Extract path and query from full URL
            const urlObj = new URL(url);
            const pathAndQuery = urlObj.pathname + urlObj.search;
            
            // Generate signature
            const signature = generateRequestSignature(
                signingSecret,
                timestamp,
                nonce,
                'POST',
                pathAndQuery,
                bodyString
            );
            
            headers['X-Payscribe-Timestamp'] = timestamp;
            headers['X-Payscribe-Nonce'] = nonce;
            headers['X-Payscribe-Signature'] = signature;
            
            console.log('🔐 Request Signing Enabled');
            console.log('  Timestamp:', timestamp);
            console.log('  Nonce:', nonce);
            console.log('  Path:', pathAndQuery);
            console.log('  Body SHA256:', crypto.createHash('sha256').update(bodyString).digest('hex'));
            console.log('  Signature:', signature.substring(0, 20) + '...');
        } else {
            console.log('⚠️  No signing secret provided - request signing disabled');
            console.log('   Add signing secret (pss_live_... or pss_test_...) to enable');
            console.log('   Get it from: Payscribe Dashboard > Settings > API Keys > Request Signing');
        }
        
        // Make request to Payscribe
        const response = await axios.post(url, bodyString, {
            headers,
            timeout: 60000
        });
        
        console.log('\n=== Payscribe API Response ===');
        console.log('Status:', response.status);
        console.log('Data:', JSON.stringify(response.data, null, 2));
        
        res.json({
            success: true,
            httpStatus: response.status,
            statusText: response.statusText,
            data: response.data,
            timestamp: new Date().toISOString(),
            mock: false
        });
        
    } catch (error) {
        console.error('\n=== Payscribe API Error ===');
        console.error('Error:', error.message);
        
        if (error.response) {
            console.error('Status:', error.response.status);
            console.error('Data:', error.response.data);
            
            res.status(error.response.status).json({
                success: false,
                httpStatus: error.response.status,
                statusText: error.response.statusText,
                error: error.response.data,
                timestamp: new Date().toISOString(),
                mock: false
            });
        } else {
            res.status(500).json({
                success: false,
                error: error.message,
                helpText: 'If you see ENOTFOUND, the API URL might be incorrect. Check PAYSCRIBE_API_RESEARCH.md for help finding the correct endpoint.',
                timestamp: new Date().toISOString(),
                mock: false
            });
        }
    }
});

// Health check endpoint
app.get('/api/health', (req, res) => {
    res.json({
        status: 'ok',
        message: 'Payscribe API Test Server is running',
        timestamp: new Date().toISOString(),
        mockMode: MOCK_MODE,
        endpoints: {
            health: 'GET /api/health',
            payscribePost: 'POST /api/payscribe/*',
            payscribeGet: 'GET /api/payscribe/*',
            testDataLookup: 'GET /api/payscribe/data/lookup?network=mtn'
        }
    });
});

// Test endpoint to verify GET is working
app.get('/api/test-data-lookup', async (req, res) => {
    try {
        const network = req.query.network || 'mtn';
        const url = `${PAYSCRIBE_TEST_URL}/data/lookup?network=${network}`;
        
        console.log('Testing data lookup:', url);
        
        const response = await axios.get(url, {
            headers: {
                'Authorization': `Bearer ${API_KEY}`,
                'Accept': 'application/json'
            },
            timeout: 60000
        });

        res.json({
            success: true,
            message: 'Direct test successful',
            plansCount: response.data?.message?.details?.[0]?.plans?.length || 0,
            data: response.data
        });
    } catch (error) {
        res.status(500).json({
            success: false,
            error: error.message,
            stack: error.stack
        });
    }
});

// GET endpoint for data lookup and other GET requests
app.get('/api/payscribe/*', async (req, res) => {
    try {
        const endpoint = req.params[0];
        const queryString = Object.keys(req.query)
            .map(key => `${key}=${encodeURIComponent(req.query[key])}`)
            .join('&');

        console.log('\n=== Payscribe API GET Request ===');
        console.log('Endpoint:', endpoint);
        console.log('Query:', queryString);
        console.log('Full path:', req.path);
        console.log('Query params:', req.query);

        // For GET requests, use test environment by default
        const baseUrl = PAYSCRIBE_TEST_URL;
        const url = `${baseUrl}/${endpoint}${queryString ? '?' + queryString : ''}`;

        console.log('URL:', url);
        console.log('API Key:', API_KEY.substring(0, 15) + '...');

        // Make request to Payscribe
        const response = await axios.get(url, {
            headers: {
                'Authorization': `Bearer ${API_KEY}`,
                'Accept': 'application/json'
            },
            timeout: 60000
        });

        console.log('\n=== Payscribe API Response ===');
        console.log('Status:', response.status);
        console.log('Plans count:', response.data?.message?.details?.[0]?.plans?.length || 0);

        res.json({
            success: true,
            httpStatus: response.status,
            statusText: response.statusText,
            data: response.data,
            timestamp: new Date().toISOString()
        });

    } catch (error) {
        console.error('\n=== Payscribe API GET Error ===');
        console.error('Error:', error.message);
        console.error('Path:', req.path);

        if (error.response) {
            console.error('Status:', error.response.status);
            console.error('Data:', error.response.data);

            res.status(error.response.status).json({
                success: false,
                httpStatus: error.response.status,
                statusText: error.response.statusText,
                error: error.response.data,
                timestamp: new Date().toISOString()
            });
        } else {
            res.status(500).json({
                success: false,
                error: error.message,
                path: req.path,
                endpoint: req.params[0],
                timestamp: new Date().toISOString()
            });
        }
    }
});

// Health check endpoint (keep old one for compatibility)
app.get('/api/health-old', (req, res) => {
    res.json({
        status: 'ok',
        message: 'Payscribe Test Server is running',
        timestamp: new Date().toISOString()
    });
});

// Serve the test HTML
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, '..', 'test_payscribe.html'));
});

// Start server
app.listen(PORT, () => {
    console.log('\n╔════════════════════════════════════════════════╗');
    console.log('║   🧪 Payscribe API Test Server Started        ║');
    console.log('╚════════════════════════════════════════════════╝\n');
    console.log(`📡 Server: http://localhost:${PORT}`);
    console.log(`🌐 Test Page: http://localhost:${PORT}/`);
    console.log(`💚 Health: http://localhost:${PORT}/api/health`);
    console.log(`\n🔑 API Key: ${API_KEY.substring(0, 20)}...`);
    console.log(`\n${MOCK_MODE ? '⚠️  MOCK MODE: ON' : '✅ REAL API MODE: ON'}`);
    if (MOCK_MODE) {
        console.log('   Using fake responses for testing');
        console.log('   Set MOCK_MODE = false in server.js to use real API');
    }
    console.log('\n✨ Ready to test!\n');
    console.log('📚 Need help finding API endpoint?');
    console.log('   See: PAYSCRIBE_API_RESEARCH.md\n');
});
