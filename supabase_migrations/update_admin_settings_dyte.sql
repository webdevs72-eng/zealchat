-- ============================================================================
-- Migrate admin_settings from Agora to Dyte
-- ============================================================================
-- This migration replaces agora_app_id column with dyte_api_key in admin_settings table

-- Step 1: Add new dyte_api_key column if it doesn't exist
ALTER TABLE admin_settings
ADD COLUMN IF NOT EXISTS dyte_api_key TEXT DEFAULT '';

-- Step 2: Drop old agora_app_id column if it exists
ALTER TABLE admin_settings
DROP COLUMN IF EXISTS agora_app_id;

-- Step 3: Update RPC function to return dyte_api_key instead of agora_app_id
DROP FUNCTION IF EXISTS public.get_admin_settings() CASCADE;

CREATE OR REPLACE FUNCTION public.get_admin_settings()
RETURNS TABLE (
  id UUID,
  strowallet_public_key TEXT,
  strowallet_secret_key TEXT,
  dyte_api_key TEXT,
  updated_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    admin_settings.id,
    admin_settings.strowallet_public_key,
    admin_settings.strowallet_secret_key,
    admin_settings.dyte_api_key,
    admin_settings.updated_at
  FROM public.admin_settings
  LIMIT 1;
END;
$$ LANGUAGE plpgsql STABLE;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION public.get_admin_settings() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_settings() TO anon;

-- ============================================================================
-- Verify the migration
-- ============================================================================
SELECT 
  id,
  strowallet_public_key,
  strowallet_secret_key,
  dyte_api_key,
  updated_at
FROM admin_settings
LIMIT 1;
