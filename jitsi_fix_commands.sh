#!/bin/bash
# Jitsi Video Fix Commands
# Run these commands one by one on your Jitsi VPS after SSH connection

echo "📝 Step 1: Backup original config"
sudo cp /etc/jitsi/meet/call.zealmessenger.chat-config.js /etc/jitsi/meet/call.zealmessenger.chat-config.js.backup

echo "📝 Step 2: Edit Jitsi config file"
sudo nano /etc/jitsi/meet/call.zealmessenger.chat-config.js

# In nano editor, find and change these lines:
# Look for a section like:
#
# var config = {
#     ...
#     startWithVideoMuted: true,  <- Change to false
#     startWithAudioMuted: false,
#     ...
# }
#
# Make sure these settings exist (add if missing):
#
# startWithVideoMuted: false,
# startWithAudioMuted: false,
# disableVideoForOthers: false,
# enableLayerSuspension: false,
#
# Save: Ctrl+O, Enter, then Ctrl+X to exit

echo "📝 Step 3: Restart Jitsi services"
sudo systemctl restart prosody
sudo systemctl restart jicofo
sudo systemctl restart jitsi-videobridge2

echo "✅ Done! Test your video call now"

# Optional: Check service status
sudo systemctl status jicofo
sudo systemctl status jitsi-videobridge2
