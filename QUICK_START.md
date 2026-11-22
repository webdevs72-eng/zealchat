# Quick Start Guide - Complete Your Setup

## 🚀 Do This First (Critical for uploads to work)

### Step 1: Create Supabase Storage Buckets
Go to your Supabase project dashboard → Storage → Create these 3 buckets:

1. **merchant_media** (Public) - for merchant logos/banners
2. **product_images** (Public) - for product images  
3. **chat_media** (Public) - for chat files/images/voice

For each bucket, set this RLS policy:
```
INSERT: `auth.uid() IS NOT NULL`
SELECT: true (public)
```

**Time: 5 minutes**

---

## ✅ Verify These Are Fixed

- [ ] Click merchant dashboard - now goes to dashboard (not home)
- [ ] From merchant dashboard, click action buttons - they work
- [ ] Press back button from merchant screens - goes back (doesn't crash)
- [ ] Featured merchants show on home tab
- [ ] Products show on home tab

---

## 📱 Optional: Implement Chat Features

### Step 2: Install Packages (Optional)
```bash
cd zealchat_flutter
flutter pub add image_picker file_picker record audio_waveforms
```

### Step 3: Update Chat Screen UI
Edit `lib/features/chats/screens/chat_screens.dart`:

Find the media options (Gallery, File, Voice Note) that say "coming soon" and replace with actual implementation from `CHAT_FEATURES_IMPLEMENTATION.md`

**Time: 30 minutes**

### Step 4: Test Chat Uploads
- Open a chat
- Click the + button → Gallery/File/Voice Note
- Should upload and appear in chat

---

## 🧪 Testing Checklist

### Merchant Features
- [ ] Go to Profile tab
- [ ] Click "Become a Merchant" button
- [ ] Upload merchant logo image - should upload to `merchant_media` bucket
- [ ] Fill form and submit
- [ ] Go back and wait for admin approval
- [ ] After approval, click "Merchant Dashboard"
- [ ] Dashboard shows your info
- [ ] Click "Add Product"
- [ ] Upload product images - should upload to `product_images` bucket
- [ ] Back button works throughout

### Home Tab
- [ ] Featured merchants show with featured badge
- [ ] Merchants sorted by featured first, then rating
- [ ] Products sorted by featured first, then rating

### Chat (if implemented)
- [ ] Start a chat
- [ ] Click + to send image/file/voice
- [ ] Media uploads and shows in chat
- [ ] Click user name in chat header
- [ ] See profile options menu

---

## ❌ Troubleshooting

### Upload fails with "bucket not found"
**Solution**: Did you create the storage buckets in Supabase?
- Go to Supabase dashboard
- Storage → Create buckets as shown above
- Set them to Public

### Routes show "page not found /merchant/dashboard"
**Solution**: Already fixed! Just rebuild:
```bash
flutter clean
flutter pub get
flutter run
```

### Back button crashes on merchant screens
**Solution**: Already fixed! Rebuild the app as above.

### Chat file upload buttons still say "coming soon"
**Solution**: You need to update the UI. Follow Step 3 in Optional section above.

---

## 📚 Reference Files

- **SUPABASE_STORAGE_SETUP.md** - Detailed bucket setup with RLS policies
- **CHAT_FEATURES_IMPLEMENTATION.md** - Complete code for chat features
- **FIXES_SUMMARY.md** - What was fixed and why

---

## 🎯 Current Status

- ✅ Merchant navigation fixed
- ✅ Back button working
- ✅ Upload infrastructure ready
- ✅ Chat upload backend ready
- ⏳ Chat UI implementation (optional)
- ⏳ Supabase buckets (you need to create these)

---

**Ready to go!** 

For any issues, check the troubleshooting section or review the detailed guides.

