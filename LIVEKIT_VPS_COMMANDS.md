# LiveKit VPS Setup Commands

## Quick Start - Copy and Paste This

### Step 1: SSH into your VPS
```bash
ssh root@call.zealmessenger.chat
# Or: ssh root@185.174.252.82
```

### Step 2: Stop Old Jitsi (if running)
```bash
cd /opt/zealchat/docker-jitsi-meet-stable-11248-2
docker compose down
cd ~
```

### Step 3: Download and Run Setup Script
```bash
# Download the setup script
curl -o setup_livekit.sh https://raw.githubusercontent.com/YOUR_GITHUB/setup_livekit.sh

# Or copy from local (you'll need to copy the vps_setup_livekit.sh to VPS)
# Use: scp vps_setup_livekit.sh root@call.zealmessenger.chat:~/setup_livekit.sh

# Make executable
chmod +x setup_livekit.sh

# Run installation
./setup_livekit.sh
```

---

## Manual Installation (if script fails)

### 1. Install Docker (if not installed)
```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
rm get-docker.sh
systemctl enable docker
systemctl start docker
```

### 2. Create Directory Structure
```bash
mkdir -p /opt/livekit/{config,logs,caddy/data,caddy/config}
cd /opt/livekit
```

### 3. Generate API Keys
```bash
API_KEY=$(openssl rand -hex 16)
API_SECRET=$(openssl rand -base64 32)

echo "API_KEY: $API_KEY"
echo "API_SECRET: $API_SECRET"

# Save them!
cat > /opt/livekit/credentials.txt << EOF
API_KEY: $API_KEY
API_SECRET: $API_SECRET
WebSocket URL: wss://call.zealmessenger.chat
EOF
```

### 4. Create LiveKit Config
```bash
cat > /opt/livekit/config/livekit.yaml << 'YAML'
port: 7880
bind_addresses:
  - "0.0.0.0"

rtc:
  port_range_start: 50000
  port_range_end: 60000
  use_external_ip: true
  tcp_port: 7881
  udp_port: 7882
  ice_servers:
    - urls:
        - stun:stun.l.google.com:19302

keys:
  YOUR_API_KEY: YOUR_API_SECRET  # Replace with generated keys

logging:
  level: info

room:
  auto_create: true
  empty_timeout: 300
  max_participants: 50
YAML

# Replace placeholders with actual keys
sed -i "s/YOUR_API_KEY/$API_KEY/" /opt/livekit/config/livekit.yaml
sed -i "s/YOUR_API_SECRET/$API_SECRET/" /opt/livekit/config/livekit.yaml
```

### 5. Create Docker Compose File
```bash
cat > /opt/livekit/docker-compose.yml << 'YAML'
version: '3.9'

services:
  livekit:
    image: livekit/livekit-server:v1.7.2
    container_name: livekit-server
    command: --config /etc/livekit.yaml
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./config/livekit.yaml:/etc/livekit.yaml:ro
      - ./logs:/logs
    environment:
      - LIVEKIT_CONFIG=/etc/livekit.yaml

  caddy:
    image: caddy:2-alpine
    container_name: livekit-caddy
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
      - "443:443/udp"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./caddy/data:/data
      - ./caddy/config:/config
YAML
```

### 6. Create Caddyfile (SSL Proxy)
```bash
cat > /opt/livekit/Caddyfile << 'CADDY'
call.zealmessenger.chat {
    reverse_proxy localhost:7880 {
        header_up Upgrade {http.request.header.Upgrade}
        header_up Connection {http.request.header.Connection}
        header_up Host {http.request.host}
        header_up X-Real-IP {http.request.remote.host}
        header_up X-Forwarded-For {http.request.remote.host}
        header_up X-Forwarded-Proto {http.request.scheme}
    }
    
    log {
        output file /data/access.log
    }
}
CADDY
```

### 7. Configure Firewall
```bash
# Using UFW
ufw allow 22/tcp    # SSH
ufw allow 80/tcp    # HTTP
ufw allow 443/tcp   # HTTPS
ufw allow 443/udp   # HTTP/3
ufw allow 7881/tcp  # RTC TCP
ufw allow 7882/udp  # RTC UDP
ufw allow 50000:60000/udp  # Media ports
ufw --force enable
```

### 8. Start Services
```bash
cd /opt/livekit
docker compose pull
docker compose up -d
```

### 9. Check Status
```bash
docker compose ps
docker compose logs livekit
docker compose logs caddy
```

---

## Post-Installation

### View API Credentials
```bash
cat /opt/livekit/credentials.txt
```

### Test WebSocket Connection
```bash
# Wait 2-3 minutes for SSL certificate
curl -I https://call.zealmessenger.chat
# Should show: HTTP/2 or HTTP/1.1
```

### Monitor Logs
```bash
cd /opt/livekit

# LiveKit logs
docker compose logs -f livekit

# Caddy logs
docker compose logs -f caddy

# Both
docker compose logs -f
```

### Restart Services
```bash
cd /opt/livekit
docker compose restart
```

### Stop Services
```bash
cd /opt/livekit
docker compose down
```

### Update LiveKit
```bash
cd /opt/livekit
docker compose pull
docker compose up -d
```

---

## Troubleshooting

### Check if ports are open
```bash
netstat -tlnp | grep -E '(80|443|7880|7881|7882)'
```

### Check Docker status
```bash
docker ps
docker compose ps
```

### View full logs
```bash
cd /opt/livekit
docker compose logs --tail=100 livekit
docker compose logs --tail=100 caddy
```

### Test from outside
```bash
# From your local machine
curl -I https://call.zealmessenger.chat

# Test WebSocket (requires wscat: npm install -g wscat)
wscat -c wss://call.zealmessenger.chat
```

### SSL Certificate Issues
```bash
# Check Caddy logs
docker compose logs caddy | grep -i cert

# Force SSL renewal
docker compose restart caddy
```

### Firewall blocking?
```bash
# Check firewall status
ufw status verbose

# Temporarily disable to test (DON'T leave it off!)
ufw disable
# Test your connection
# Then re-enable:
ufw enable
```

---

## Important Files

- **Config**: `/opt/livekit/config/livekit.yaml`
- **Credentials**: `/opt/livekit/credentials.txt` (chmod 600)
- **Docker Compose**: `/opt/livekit/docker-compose.yml`
- **Caddyfile**: `/opt/livekit/Caddyfile`
- **Logs**: `/opt/livekit/logs/`
- **SSL Certs**: `/opt/livekit/caddy/data/caddy/certificates/`

---

## Security Checklist

- [ ] API credentials saved securely
- [ ] Firewall configured (only required ports open)
- [ ] SSL certificate generated (check with `curl -I https://call.zealmessenger.chat`)
- [ ] Old Jitsi containers stopped
- [ ] Credentials file has restricted permissions (`chmod 600 /opt/livekit/credentials.txt`)
- [ ] Regular backups scheduled for `/opt/livekit/config/`

---

## Quick Health Check
```bash
#!/bin/bash
echo "=== LiveKit Health Check ==="
echo ""
echo "1. Docker Status:"
docker ps | grep livekit
echo ""
echo "2. Port Listening:"
netstat -tlnp | grep -E '(80|443|7880)'
echo ""
echo "3. Recent Errors:"
docker compose logs --tail=20 livekit | grep -i error
echo ""
echo "4. SSL Certificate:"
curl -sI https://call.zealmessenger.chat | head -n 1
echo ""
echo "5. Disk Space:"
df -h /opt/livekit
echo ""
```

---

## Next Steps After VPS Setup

1. **Save credentials** from `/opt/livekit/credentials.txt`
2. **Add to Firebase Secrets**:
   - `LIVEKIT_API_KEY`
   - `LIVEKIT_API_SECRET`
   - `LIVEKIT_URL` = `wss://call.zealmessenger.chat`
3. **Implement Cloud Functions** for token generation
4. **Integrate Flutter SDK** in the app
5. **Test P2P calls** first, then group calls
