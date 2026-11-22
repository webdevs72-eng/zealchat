# Supabase Storage Bucket Setup Guide

The platform requires three storage buckets to be created in your Supabase project for file uploads to work correctly.

## Required Buckets

### 1. **merchant_media** (for merchant logos and banners)
- **Name**: `merchant_media`
- **Public**: Yes (allows public URL access for images)
- **Folder structure**: `{merchant_id}/logo.ext` and `{merchant_id}/banner.ext`
- **Used by**: Merchant application screen, merchant dashboard
- **File types**: JPEG, PNG, GIF, WebP
- **Max file size**: 5MB per file

### 2. **product_images** (for product images)
- **Name**: `product_images`
- **Public**: Yes (allows public URL access for product images)
- **Folder structure**: `{merchant_id}/{timestamp}.ext`
- **Used by**: Product form screen (add/edit products)
- **File types**: JPEG, PNG, GIF, WebP
- **Max file size**: 5MB per file

### 3. **chat_media** (for chat files and voice notes)
- **Name**: `chat_media`
- **Public**: Yes (allows public URL access for media)
- **Folder structure**: `{conversation_id}/{user_id}/{timestamp}.ext`
- **Used by**: Chat messaging (files, images, voice notes)
- **File types**: All types (PDF, DOC, MP3, M4A, JPEG, PNG, etc.)
- **Max file size**: 50MB per file

## Steps to Create Buckets in Supabase Dashboard

1. **Go to your Supabase project**
   - Open [supabase.com](https://supabase.com)
   - Select your project

2. **Navigate to Storage**
   - In the left sidebar, click "Storage"

3. **Create First Bucket: merchant_media**
   - Click "Create a new bucket"
   - Name: `merchant_media`
   - Check "Public bucket" checkbox
   - Click "Create bucket"

4. **Create Second Bucket: product_images**
   - Click "Create a new bucket"
   - Name: `product_images`
   - Check "Public bucket" checkbox
   - Click "Create bucket"

5. **Create Third Bucket: chat_media**
   - Click "Create a new bucket"
   - Name: `chat_media`
   - Check "Public bucket" checkbox
   - Click "Create bucket"

## RLS (Row Level Security) Policies

For each bucket, set the following RLS policies to allow authenticated users to upload their own files:

### Policy for merchant_media
- **Operation**: INSERT
- **For**: Authenticated users
- **Policy**: `auth.uid() IS NOT NULL`
- **With check**: Allow uploads by authenticated users

### Policy for product_images
- **Operation**: INSERT
- **For**: Authenticated users
- **Policy**: `auth.uid() IS NOT NULL`
- **With check**: Allow uploads by authenticated users

### Policy for chat_media
- **Operation**: INSERT
- **For**: Authenticated users
- **Policy**: `auth.uid() IS NOT NULL`
- **With check**: Allow uploads by authenticated users

## Verification

After creating the buckets, test by:

1. **Test Merchant Upload**
   - Navigate to Profile → Become a Merchant
   - Try uploading a merchant logo and banner
   - Should see success message

2. **Test Product Upload**
   - Navigate to Merchant Dashboard → Add Product
   - Try uploading product images
   - Should see success message

3. **Test Chat Upload** (after chat feature is implemented)
   - Open a chat conversation
   - Try uploading files and images
   - Should see success message

## Troubleshooting

### "Bucket not found" Error
- Verify bucket names are spelled correctly (case-sensitive)
- Ensure buckets are set to "Public"
- Check that you're using the correct Supabase project

### "Permission denied" Error
- Verify RLS policies are correctly configured
- Check that user is authenticated
- Ensure public access is enabled for the bucket

### Upload Fails
- Check file size (must be under limits)
- Verify file format is supported
- Check network connection
- Review Supabase logs for detailed errors
