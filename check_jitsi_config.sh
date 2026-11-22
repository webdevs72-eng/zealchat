#!/bin/bash
# Commands to check Jitsi configuration and fix lobby issue

echo "=========================================="
echo "1. Checking Prosody configuration for lobby settings"
echo "=========================================="
grep -E 'lobby|muc_lobby' /root/.jitsi-meet-cfg/prosody/conf.d/meet.jitsi.cfg.lua

echo ""
echo "=========================================="
echo "2. Checking Docker .env for ENABLE_LOBBY"
echo "=========================================="
cd /opt/zealchat/docker-jitsi-meet-stable-11248-2
grep ENABLE_LOBBY .env

echo ""
echo "=========================================="
echo "3. Checking if muc_lobby_rooms module is loaded"
echo "=========================================="
grep -A 20 'Component "conference' /root/.jitsi-meet-cfg/prosody/conf.d/meet.jitsi.cfg.lua

echo ""
echo "=========================================="
echo "4. Checking web config for lobby settings"
echo "=========================================="
grep -E 'enableLobby|disableLobby' /root/.jitsi-meet-cfg/web/config.js

echo ""
echo "=========================================="
echo "5. Current .env authentication settings"
echo "=========================================="
grep -E 'ENABLE_AUTH|ENABLE_GUESTS|JWT' .env | head -20
