# LiveKit Setup Checklist for ZealChat

## 📋 Pre-Setup Checklist
- [ ] VPS access confirmed: `ssh root@call.zealmessenger.chat`
- [ ] Domain resolves: `ping call.zealmessenger.chat`
- [ ] Docker installed on VPS (script will install if missing)
- [ ] Jitsi containers stopped (script will handle this)

---

## 🚀 Setup Steps

### Step 1: Transfer Setup Script to VPS
```bash
# From your Windows machine (PowerShell or Git Bash)
scp vps_setup_livekit.sh root@call.zealmessenger.chat:~/
```
- [ ] Script transferred successfully

### Step 2: Connect to VPS
```bash
ssh root@call.zealmessenger.chat
```
- [ ] Connected to VPS

### Step 3: Stop Old Jitsi (if running)
```bash
cd /opt/zealchat/docker-jitsi-meet-stable-11248-2
docker compose down
cd ~
```
- [ ] Jitsi containers stopped
- [ ] No port conflicts

### Step 4: Run LiveKit Setup
```bash
chmod +x vps_setup_livekit.sh
./vps_setup_livekit.sh
```
- [ ] Script executed successfully
- [ ] No errors during installation
- [ ] Services started

### Step 5: Save API Credentials
```bash
cat /opt/livekit/credentials.txt
```

**Copy and save these values:**
```
API_KEY: ________________________________
API_SECRET: _____________________________
WebSocket URL: wss://call.zealmessenger.chat
```
- [ ] Credentials copied to safe location

### Step 6: Verify Installation
```bash
# Check services are running
cd /opt/livekit && docker compose ps

# Expected output:
# NAME                 IMAGE                              STATUS
# livekit-server       livekit/livekit-server:v1.7.2     Up
# livekit-caddy        caddy:2-alpine                     Up
```
- [ ] livekit-server is Up
- [ ] livekit-caddy is Up

### Step 7: Wait for SSL Certificate (2-3 minutes)
```bash
# Check Caddy logs for certificate generation
docker compose logs caddy | grep -i certificate
```
- [ ] SSL certificate obtained successfully

### Step 8: Test Connection
```bash
# Should return HTTP/2 or HTTP/1.1
curl -I https://call.zealmessenger.chat

# Expected response:
# HTTP/2 101 Switching Protocols
# or
# HTTP/1.1 101 Switching Protocols
```
- [ ] HTTPS connection successful
- [ ] No SSL errors

---

## 🔧 Verification Checklist

### VPS Status
- [ ] LiveKit server running: `docker ps | grep livekit-server`
- [ ] Caddy proxy running: `docker ps | grep livekit-caddy`
- [ ] No container crashes: `docker compose ps` shows all "Up"

### Network Status
- [ ] Port 80 open: `netstat -tlnp | grep :80`
- [ ] Port 443 open: `netstat -tlnp | grep :443`
- [ ] Port 7880 listening: `netstat -tlnp | grep :7880`
- [ ] Firewall configured: `ufw status`

### SSL Status
- [ ] Certificate generated: `ls -la /opt/livekit/caddy/data/caddy/certificates/`
- [ ] HTTPS works: `curl -I https://call.zealmessenger.chat`
- [ ] No certificate errors in logs: `docker compose logs caddy | grep -i error`

### LiveKit Status
- [ ] No errors in logs: `docker compose logs livekit | grep -i error`
- [ ] WebSocket endpoint accessible: `curl https://call.zealmessenger.chat`
- [ ] API keys loaded correctly (check config)

---

## 📝 Post-Installation Actions

### 1. Add Credentials to Firebase Secrets
**Firebase Console → Functions → Secrets → Add Secret**

Add these three secrets:
```
Name: LIVEKIT_API_KEY
Value: [Your API_KEY from credentials.txt]

Name: LIVEKIT_API_SECRET
Value: [Your API_SECRET from credentials.txt]

Name: LIVEKIT_URL
Value: wss://call.zealmessenger.chat
```
- [ ] LIVEKIT_API_KEY added to Firebase
- [ ] LIVEKIT_API_SECRET added to Firebase
- [ ] LIVEKIT_URL added to Firebase

### 2. Backup Configuration Files
```bash
# Create backup
cd /opt/livekit
tar -czf ~/livekit_config_backup_$(date +%Y%m%d).tar.gz config/ credentials.txt

# Download backup to local machine
# On your local machine:
scp root@call.zealmessenger.chat:~/livekit_config_backup_*.tar.gz .
```
- [ ] Configuration backed up
- [ ] Backup downloaded to local machine

### 3. Set Up Monitoring (Optional)
```bash
# Create a health check script
cat > /opt/livekit/healthcheck.sh << 'SCRIPT'
#!/bin/bash
curl -sf https://call.zealmessenger.chat > /dev/null
if [ $? -eq 0 ]; then
    echo "$(date): LiveKit is healthy"
else
    echo "$(date): LiveKit is DOWN!" | mail -s "LiveKit Alert" your@email.com
    cd /opt/livekit && docker compose restart
fi
SCRIPT

chmod +x /opt/livekit/healthcheck.sh

# Add to cron (runs every 5 minutes)
echo "*/5 * * * * /opt/livekit/healthcheck.sh >> /var/log/livekit_health.log 2>&1" | crontab -
```
- [ ] Health check script created
- [ ] Cron job scheduled

---

## 🎯 Next Steps

### Immediate
1. [ ] **Implement Cloud Functions** - Create token generation functions
   - See: `LIVEKIT_IMPLEMENTATION_GUIDE.md` → Section 2
2. [ ] **Test locally** - Use LiveKit CLI to test server
3. [ ] **Verify WebSocket** - Use browser dev tools or wscat

### This Week
1. [ ] **Flutter SDK Integration** - Add livekit_client package
2. [ ] **Build Call UI** - Create call screens
3. [ ] **Test P2P Calls** - 1-on-1 voice/video
4. [ ] **Test Group Calls** - Multi-party calls

### Monitoring
1. [ ] Check logs daily: `docker compose logs --tail=100 livekit`
2. [ ] Monitor disk space: `df -h /opt/livekit`
3. [ ] Check certificate expiry: Caddy auto-renews, but verify monthly
4. [ ] Review error logs weekly

---

## 🆘 Troubleshooting Quick Reference

### Services won't start
```bash
# Check logs
docker compose logs livekit
docker compose logs caddy

# Check for port conflicts
netstat -tlnp | grep -E '(80|443|7880)'

# Restart services
docker compose restart
```

### SSL certificate issues
```bash
# View Caddy logs
docker compose logs caddy | grep -i cert

# Force certificate renewal
docker compose restart caddy

# Wait 2-3 minutes and test
curl -I https://call.zealmessenger.chat
```

### Can't connect from app
```bash
# Verify WebSocket is accessible
curl https://call.zealmessenger.chat

# Check firewall
ufw status verbose

# Test from outside VPS (on local machine)
telnet call.zealmessenger.chat 443
```

### High CPU/Memory usage
```bash
# Check resource usage
docker stats

# Check active rooms
docker compose logs livekit | grep -i "room created"

# Restart if needed
docker compose restart livekit
```

---

## 📞 Support Resources

- **LiveKit Docs**: https://docs.livekit.io
- **GitHub Issues**: https://github.com/livekit/livekit/issues
- **Discord Community**: https://livekit.io/discord
- **Our Implementation Guide**: `LIVEKIT_IMPLEMENTATION_GUIDE.md`

---

## ✅ Final Validation

Before moving to Firebase Cloud Functions implementation:

- [ ] VPS setup complete
- [ ] Services running without errors
- [ ] SSL certificate active
- [ ] Credentials saved securely
- [ ] Firebase Secrets configured
- [ ] Backup created
- [ ] Firewall configured
- [ ] Monitoring enabled (optional)

**Status**: Ready for Cloud Functions Implementation ✨

---

*Last Updated: $(date)*
*VPS: call.zealmessenger.chat (185.174.252.82)*
*Domain: call.zealmessenger.chat*
