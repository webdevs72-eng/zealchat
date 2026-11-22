# Call System - Fixing Now

## Issues Found

1. ✅ **FIXED**: Custom modal listener disabled in main_screen.dart
2. ✅ **FIXED**: Navigation now uses `room_name` instead of Firestore `callId`
3. ✅ **FIXED**: Switched to RTDB service in providers
4. ⏳ **FIXING NOW**: CallServiceRTDB has different API than old CallService

## The Problem

`CallServiceRTDB` and `CallService` have different method signatures:
- Old: `updateCallStatus(callId, status, ...)`
- New: Different API focused on RTDB

## Solution

Keep BOTH services temporarily:
- Use `CallService` (Firestore) for history/search
- Use `CallServiceRTDB` for real-time signaling

OR: Update all code to use RTDB service only

## Quick Fix

Since the custom modal is now disabled, CallKit handles everything.
Just need to keep using old service for now, OR update all references.

Let me revert the provider change and keep using the old service for non-signaling operations.
