#!/bin/bash
#
# LiveKit VPS Setup Script for ZealChat
# VPS: call.zealmessenger.chat (185.174.252.82)
# 
# This script installs and configures LiveKit for production use
#

set -e  # Exit on error

echo "=================================================="
echo "  LiveKit Installation for ZealChat"
echo "  VPS: call.zealmessenger.chat"
echo "=================================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
DOMAIN="call.zealmessenger.chat"
LIVEKIT_DIR="/opt/livekit"
LIVEKIT_VERSION="v1.7.2"  # Latest stable as of Nov 2026

echo -e "${CYAN}Step 1: Checking prerequisites...${NC}"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}" 
   exit 1
fi

# Check Docker installation
if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}Docker not found. Installing Docker...${NC}"
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    systemctl enable docker
    systemctl start docker
    echo -e "${GREEN}✓ Docker installed${NC}"
else
    echo -e "${GREEN}✓ Docker already installed${NC}"
fi

# Check Docker Compose
if ! command -v docker compose &> /dev/null; then
    echo -e "${RED}Docker Compose not found. Please install Docker Compose v2${NC}"
    exit 1
else
    echo -e "${GREEN}✓ Docker Compose available${NC}"
fi

echo ""
echo -e "${CYAN}Step 2: Creating LiveKit directory structure...${NC}"

# Create directory structure
mkdir -p $LIVEKIT_DIR/{config,logs,caddy/data,caddy/config}
cd $LIVEKIT_DIR

echo -e "${GREEN}✓ Directory structure created${NC}"

echo ""
echo -e "${CYAN}Step 3: Generating secure API keys...${NC}"

# Generate random API credentials
API_KEY=$(openssl rand -hex 16)
API_SECRET=$(openssl rand -base64 32)

echo "API_KEY: $API_KEY"
echo "API_SECRET: $API_SECRET"
echo ""
echo -e "${YELLOW}⚠️  SAVE THESE CREDENTIALS - You'll need them for Firebase Functions!${NC}"
echo ""

# Save to a secure file
cat > $LIVEKIT_DIR/credentials.txt << EOF
================================================
LiveKit API Credentials for ZealChat
Generated: $(date)
================================================

API_KEY: $API_KEY
API_SECRET: $API_SECRET

Domain: $DOMAIN
WebSocket URL: wss://$DOMAIN

================================================
IMPORTANT: Store these in Firebase Secrets:
1. Go to Firebase Console
2. Navigate to Functions > Secrets
3. Add: LIVEKIT_API_KEY = $API_KEY
4. Add: LIVEKIT_API_SECRET = $API_SECRET
5. Add: LIVEKIT_URL = wss://$DOMAIN
================================================
EOF

chmod 600 $LIVEKIT_DIR/credentials.txt
echo -e "${GREEN}✓ Credentials saved to $LIVEKIT_DIR/credentials.txt${NC}"

echo ""
echo -e "${CYAN}Step 4: Creating LiveKit configuration...${NC}"

# Create livekit.yaml
cat > $LIVEKIT_DIR/config/livekit.yaml << EOF
# LiveKit Configuration for ZealChat
# Production settings for call.zealmessenger.chat

port: 7880
bind_addresses:
  - "0.0.0.0"

rtc:
  # Port range for WebRTC media
  port_range_start: 50000
  port_range_end: 60000
  
  # Use TCP for better firewall compatibility
  use_external_ip: true
  tcp_port: 7881
  
  # UDP for lower latency (optional)
  udp_port: 7882
  
  # ICE servers for NAT traversal
  ice_servers:
    - urls:
        - stun:stun.l.google.com:19302
        - stun:stun1.l.google.com:19302

# Redis for horizontal scaling (optional for now)
# redis:
#   address: localhost:6379

keys:
  $API_KEY: $API_SECRET

# Logging
logging:
  level: info
  # Use 'debug' for troubleshooting
  # level: debug

# Room settings
room:
  # Auto-create rooms when joining
  auto_create: true
  
  # Empty room timeout (in seconds)
  empty_timeout: 300  # 5 minutes
  
  # Max participants per room (0 = unlimited)
  max_participants: 50
  
  # Enable recording (optional)
  enable_recording: false

# Turn server (optional - for better connectivity behind NAT)
# turn:
#   enabled: true
#   domain: $DOMAIN
#   tls_port: 5349
#   udp_port: 3478
#   external_tls: true

# Webhook for call events (optional)
# webhook:
#   api_key: your-webhook-key
#   urls:
#     - https://your-firebase-function-url/webhookHandler

# Node settings for cluster (future scaling)
# node:
#   id: node1
#   region: us-east
EOF

echo -e "${GREEN}✓ LiveKit configuration created${NC}"

echo ""
echo -e "${CYAN}Step 5: Creating Docker Compose file...${NC}"

# Create docker-compose.yml
cat > $LIVEKIT_DIR/docker-compose.yml << 'EOF'
version: '3.9'

services:
  livekit:
    image: livekit/livekit-server:v1.7.2
    container_name: livekit-server
    command: --config /etc/livekit.yaml
    restart: unless-stopped
    network_mode: host  # Required for WebRTC
    volumes:
      - ./config/livekit.yaml:/etc/livekit.yaml:ro
      - ./logs:/logs
    environment:
      - LIVEKIT_CONFIG=/etc/livekit.yaml
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"

  caddy:
    image: caddy:2-alpine
    container_name: livekit-caddy
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
      - "443:443/udp"  # HTTP/3 support
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./caddy/data:/data
      - ./caddy/config:/config
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"
EOF

echo -e "${GREEN}✓ Docker Compose configuration created${NC}"

echo ""
echo -e "${CYAN}Step 6: Creating Caddy reverse proxy configuration...${NC}"

# Create Caddyfile for SSL termination
cat > $LIVEKIT_DIR/Caddyfile << EOF
# Caddy configuration for LiveKit SSL termination
# Domain: call.zealmessenger.chat

$DOMAIN {
    # Automatic HTTPS with Let's Encrypt
    
    # WebSocket endpoint for LiveKit
    reverse_proxy localhost:7880 {
        # WebSocket headers
        header_up Upgrade {http.request.header.Upgrade}
        header_up Connection {http.request.header.Connection}
        header_up Host {http.request.host}
        header_up X-Real-IP {http.request.remote.host}
        header_up X-Forwarded-For {http.request.remote.host}
        header_up X-Forwarded-Proto {http.request.scheme}
    }
    
    # Logging
    log {
        output file /data/access.log
        format console
    }
    
    # Security headers
    header {
        # Enable HSTS
        Strict-Transport-Security "max-age=31536000; includeSubDomains; preload"
        
        # Prevent clickjacking
        X-Frame-Options "SAMEORIGIN"
        
        # XSS Protection
        X-Content-Type-Options "nosniff"
        
        # Remove server header
        -Server
    }
}
EOF

echo -e "${GREEN}✓ Caddy configuration created${NC}"

echo ""
echo -e "${CYAN}Step 7: Configuring firewall...${NC}"

# Check if ufw is installed and active
if command -v ufw &> /dev/null; then
    echo "Configuring UFW firewall..."
    
    # Allow SSH (if not already allowed)
    ufw allow 22/tcp comment 'SSH'
    
    # Allow HTTP/HTTPS for Caddy
    ufw allow 80/tcp comment 'HTTP'
    ufw allow 443/tcp comment 'HTTPS'
    ufw allow 443/udp comment 'HTTP/3'
    
    # LiveKit WebSocket (internal - Caddy proxies to it)
    # Not needed externally as Caddy handles it
    
    # WebRTC media ports
    ufw allow 7881/tcp comment 'LiveKit RTC TCP'
    ufw allow 7882/udp comment 'LiveKit RTC UDP'
    ufw allow 50000:60000/udp comment 'LiveKit RTC Media'
    
    # Reload firewall
    ufw --force enable
    
    echo -e "${GREEN}✓ Firewall configured${NC}"
else
    echo -e "${YELLOW}⚠️  UFW not found. Please configure firewall manually:${NC}"
    echo "  - Allow ports: 80, 443 (TCP), 443 (UDP)"
    echo "  - Allow ports: 7881 (TCP), 7882 (UDP)"
    echo "  - Allow ports: 50000-60000 (UDP)"
fi

echo ""
echo -e "${CYAN}Step 8: Starting LiveKit services...${NC}"

cd $LIVEKIT_DIR

# Stop any old Jitsi containers on the same ports
echo "Checking for conflicting services..."
if docker ps -a | grep -q "jitsi"; then
    echo -e "${YELLOW}Found Jitsi containers. Stopping them...${NC}"
    cd /opt/zealchat/docker-jitsi-meet-stable-11248-2 2>/dev/null && docker compose down || true
    cd $LIVEKIT_DIR
fi

# Start LiveKit
docker compose pull
docker compose up -d

echo ""
echo -e "${GREEN}✓ LiveKit services starting...${NC}"

# Wait for services to start
echo "Waiting for services to initialize..."
sleep 10

# Check status
docker compose ps

echo ""
echo -e "${CYAN}Step 9: Verifying installation...${NC}"

# Check if services are running
if docker compose ps | grep -q "livekit-server.*Up"; then
    echo -e "${GREEN}✓ LiveKit server is running${NC}"
else
    echo -e "${RED}✗ LiveKit server failed to start${NC}"
    echo "Check logs: docker compose logs livekit"
    exit 1
fi

if docker compose ps | grep -q "livekit-caddy.*Up"; then
    echo -e "${GREEN}✓ Caddy reverse proxy is running${NC}"
else
    echo -e "${RED}✗ Caddy failed to start${NC}"
    echo "Check logs: docker compose logs caddy"
    exit 1
fi

echo ""
echo "=================================================="
echo -e "${GREEN}✓ LiveKit Installation Complete!${NC}"
echo "=================================================="
echo ""
echo "📋 Installation Summary:"
echo "  • Domain: $DOMAIN"
echo "  • WebSocket URL: wss://$DOMAIN"
echo "  • HTTP Port: 80 (redirects to HTTPS)"
echo "  • HTTPS Port: 443"
echo "  • Media Ports: 50000-60000 (UDP)"
echo ""
echo "🔑 API Credentials:"
echo "  Saved to: $LIVEKIT_DIR/credentials.txt"
echo "  View with: cat $LIVEKIT_DIR/credentials.txt"
echo ""
echo "📊 Monitoring Commands:"
echo "  • Check status: cd $LIVEKIT_DIR && docker compose ps"
echo "  • View logs: docker compose logs -f livekit"
echo "  • View Caddy logs: docker compose logs -f caddy"
echo "  • Restart: docker compose restart"
echo "  • Stop: docker compose down"
echo ""
echo "🔍 Testing LiveKit:"
echo "  1. Wait 2-3 minutes for SSL certificate generation"
echo "  2. Test WebSocket: curl -I https://$DOMAIN"
echo "  3. Should return: HTTP/2 101 Switching Protocols"
echo ""
echo "🚀 Next Steps:"
echo "  1. Save API credentials from $LIVEKIT_DIR/credentials.txt"
echo "  2. Add credentials to Firebase Secrets (see credentials file)"
echo "  3. Implement LiveKit Cloud Functions"
echo "  4. Integrate LiveKit Flutter SDK in the app"
echo ""
echo "=================================================="
