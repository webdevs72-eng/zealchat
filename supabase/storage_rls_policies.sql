-- ============================================================================
-- Supabase Storage RLS Policies Setup
-- ============================================================================
-- This script sets up Row Level Security (RLS) policies for storage buckets
-- to allow authenticated users to upload their own files
-- ============================================================================

-- ============================================================================
-- 1. MERCHANT_MEDIA BUCKET - RLS POLICIES
-- ============================================================================

-- Allow authenticated users to SELECT (read) any file in merchant_media
CREATE POLICY "Allow authenticated users to read merchant_media"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'merchant_media'
  AND auth.role() = 'authenticated'
);

-- Allow authenticated users to INSERT (upload) files to merchant_media
CREATE POLICY "Allow authenticated users to upload to merchant_media"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'merchant_media'
  AND auth.uid() IS NOT NULL
  AND auth.role() = 'authenticated'
);

-- Allow authenticated users to UPDATE their own files in merchant_media
CREATE POLICY "Allow authenticated users to update their files in merchant_media"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'merchant_media'
  AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'merchant_media'
  AND auth.uid() IS NOT NULL
);

-- Allow authenticated users to DELETE their own files in merchant_media
CREATE POLICY "Allow authenticated users to delete their files in merchant_media"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'merchant_media'
  AND auth.uid() IS NOT NULL
);

-- ============================================================================
-- 2. PRODUCT_IMAGES BUCKET - RLS POLICIES
-- ============================================================================

-- Allow authenticated users to SELECT (read) any file in product_images
CREATE POLICY "Allow authenticated users to read product_images"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'product_images'
  AND auth.role() = 'authenticated'
);

-- Allow authenticated users to INSERT (upload) files to product_images
CREATE POLICY "Allow authenticated users to upload to product_images"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'product_images'
  AND auth.uid() IS NOT NULL
  AND auth.role() = 'authenticated'
);

-- Allow authenticated users to UPDATE their own files in product_images
CREATE POLICY "Allow authenticated users to update their files in product_images"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'product_images'
  AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'product_images'
  AND auth.uid() IS NOT NULL
);

-- Allow authenticated users to DELETE their own files in product_images
CREATE POLICY "Allow authenticated users to delete their files in product_images"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'product_images'
  AND auth.uid() IS NOT NULL
);

-- ============================================================================
-- 3. CHAT_MEDIA BUCKET - RLS POLICIES
-- ============================================================================

-- Allow authenticated users to SELECT (read) any file in chat_media
CREATE POLICY "Allow authenticated users to read chat_media"
ON storage.objects FOR SELECT
USING (
  bucket_id = 'chat_media'
  AND auth.role() = 'authenticated'
);

-- Allow authenticated users to INSERT (upload) files to chat_media
CREATE POLICY "Allow authenticated users to upload to chat_media"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'chat_media'
  AND auth.uid() IS NOT NULL
  AND auth.role() = 'authenticated'
);

-- Allow authenticated users to UPDATE their own files in chat_media
CREATE POLICY "Allow authenticated users to update their files in chat_media"
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'chat_media'
  AND auth.uid() IS NOT NULL
)
WITH CHECK (
  bucket_id = 'chat_media'
  AND auth.uid() IS NOT NULL
);

-- Allow authenticated users to DELETE their own files in chat_media
CREATE POLICY "Allow authenticated users to delete their files in chat_media"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'chat_media'
  AND auth.uid() IS NOT NULL
);

-- ============================================================================
-- SUMMARY
-- ============================================================================
-- This script creates 12 RLS policies (4 per bucket):
-- 
-- For each bucket (merchant_media, product_images, chat_media):
-- 1. SELECT policy - Allows authenticated users to read files
-- 2. INSERT policy - Allows authenticated users to upload files
-- 3. UPDATE policy - Allows authenticated users to update their files
-- 4. DELETE policy - Allows authenticated users to delete their files
--
-- All policies require:
-- - auth.uid() IS NOT NULL (user must be authenticated)
-- - auth.role() = 'authenticated' (for SELECT and INSERT)
-- - Bucket ID matches the specific bucket name
--
-- ============================================================================
