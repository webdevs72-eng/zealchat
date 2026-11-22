-- ============================================================================
-- Create RPC function for getting admin settings
-- ============================================================================
-- This function is called by the Flutter app to fetch admin settings
-- including Agora App ID

-- Drop existing function if it exists (optional)
DROP FUNCTION IF EXISTS public.get_admin_settings() CASCADE;

-- Create function to get admin settings
CREATE OR REPLACE FUNCTION public.get_admin_settings()
RETURNS TABLE (
  id UUID,
  strowallet_public_key TEXT,
  strowallet_secret_key TEXT,
  agora_app_id TEXT,
  updated_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    admin_settings.id,
    admin_settings.strowallet_public_key,
    admin_settings.strowallet_secret_key,
    admin_settings.agora_app_id,
    admin_settings.updated_at
  FROM public.admin_settings
  LIMIT 1;
END;
$$ LANGUAGE plpgsql STABLE;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION public.get_admin_settings() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_settings() TO anon;

-- ============================================================================
-- Alternative: Direct query if RPC doesn't work
-- ============================================================================
-- If the RPC function isn't being called, verify the admin_settings directly:
SELECT 
  id,
  strowallet_public_key,
  strowallet_secret_key,
  agora_app_id,
  updated_at
FROM admin_settings
LIMIT 1;
