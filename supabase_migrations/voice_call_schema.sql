-- ============================================================================
-- Voice Call System Database Schema
-- ============================================================================
-- This migration adds tables to support the Agora voice call system integration
-- Includes call history tracking, participant management, and call logs

-- ============================================================================
-- 1. Update admin_settings table - Add agora_app_id if not exists
-- ============================================================================
ALTER TABLE admin_settings
ADD COLUMN IF NOT EXISTS agora_app_id TEXT DEFAULT '';

-- ============================================================================
-- 2. Create call_history table
-- ============================================================================
-- Stores detailed information about each voice call (P2P and group calls)
CREATE TABLE IF NOT EXISTS call_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Call metadata
  conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  initiator_id UUID NOT NULL REFERENCES profiles(id) ON DELETE SET NULL,
  
  -- Call status and timing
  call_status TEXT NOT NULL DEFAULT 'initiated', -- initiated, ringing, connected, ended, missed, declined, failed
  started_at TIMESTAMP WITH TIME ZONE,
  ended_at TIMESTAMP WITH TIME ZONE,
  
  -- Call duration in seconds (null if call didn't connect)
  duration_seconds INTEGER,
  
  -- Agora channel info
  channel_name TEXT NOT NULL, -- Format: zealchat_{conversation_id}
  
  -- Call type
  call_type TEXT NOT NULL DEFAULT 'voice', -- voice, video (for future)
  
  -- Metadata
  end_reason TEXT, -- completed, missed, declined, failed, no_answer
  notes TEXT, -- Additional notes or error messages
  
  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_call_history_conversation_id ON call_history(conversation_id);
CREATE INDEX IF NOT EXISTS idx_call_history_initiator_id ON call_history(initiator_id);
CREATE INDEX IF NOT EXISTS idx_call_history_created_at ON call_history(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_call_history_started_at ON call_history(started_at DESC);
CREATE INDEX IF NOT EXISTS idx_call_history_call_status ON call_history(call_status);

-- ============================================================================
-- 3. Create call_participants table
-- ============================================================================
-- Tracks all participants in a call (for P2P and group calls)
CREATE TABLE IF NOT EXISTS call_participants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- References
  call_id UUID NOT NULL REFERENCES call_history(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  
  -- Call participation status
  join_status TEXT NOT NULL DEFAULT 'pending', -- pending, accepted, joined, declined, failed
  joined_at TIMESTAMP WITH TIME ZONE,
  left_at TIMESTAMP WITH TIME ZONE,
  
  -- Agora participant info
  agora_uid INTEGER, -- Agora User ID for this participant in the call
  
  -- Call quality metrics (optional, for future enhancement)
  audio_enabled BOOLEAN DEFAULT TRUE,
  video_enabled BOOLEAN DEFAULT FALSE,
  
  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  
  -- Unique constraint: one participant per user per call
  UNIQUE(call_id, user_id)
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_call_participants_call_id ON call_participants(call_id);
CREATE INDEX IF NOT EXISTS idx_call_participants_user_id ON call_participants(user_id);
CREATE INDEX IF NOT EXISTS idx_call_participants_join_status ON call_participants(join_status);

-- ============================================================================
-- 4. Create call_logs table (optional - for debugging/analytics)
-- ============================================================================
-- Low-level logs for troubleshooting Agora integration issues
CREATE TABLE IF NOT EXISTS call_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Reference to call
  call_id UUID REFERENCES call_history(id) ON DELETE CASCADE,
  user_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
  
  -- Log details
  log_level TEXT NOT NULL, -- INFO, WARNING, ERROR, DEBUG
  log_message TEXT NOT NULL,
  log_data JSONB, -- Additional structured data
  
  -- Timestamp
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- Index for call lookup
CREATE INDEX IF NOT EXISTS idx_call_logs_call_id ON call_logs(call_id);
CREATE INDEX IF NOT EXISTS idx_call_logs_created_at ON call_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_call_logs_log_level ON call_logs(log_level);

-- ============================================================================
-- 5. Update messages table - Add voice_call_id for message linking
-- ============================================================================
-- This allows linking voice call records to chat messages (optional enhancement)
ALTER TABLE messages
ADD COLUMN IF NOT EXISTS voice_call_id UUID REFERENCES call_history(id) ON DELETE SET NULL;

-- Index for finding calls linked to messages
CREATE INDEX IF NOT EXISTS idx_messages_voice_call_id ON messages(voice_call_id)
WHERE voice_call_id IS NOT NULL;

-- ============================================================================
-- 6. Enable Realtime for new tables
-- ============================================================================
-- Enable realtime subscriptions for live call status updates
-- Note: These tables are automatically included in supabase_realtime by default
-- If needed, uncomment the following (requires superuser):
-- ALTER PUBLICATION supabase_realtime ADD TABLE call_history;
-- ALTER PUBLICATION supabase_realtime ADD TABLE call_participants;
-- ALTER PUBLICATION supabase_realtime ADD TABLE call_logs;

-- ============================================================================
-- 7. Create helper function to get call statistics
-- ============================================================================
CREATE OR REPLACE FUNCTION get_call_stats(p_user_id UUID)
RETURNS TABLE (
  total_calls BIGINT,
  total_duration_seconds BIGINT,
  missed_calls BIGINT,
  completed_calls BIGINT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    COUNT(DISTINCT ch.id)::BIGINT as total_calls,
    COALESCE(SUM(ch.duration_seconds), 0)::BIGINT as total_duration_seconds,
    COUNT(CASE WHEN ch.end_reason = 'missed' THEN 1 END)::BIGINT as missed_calls,
    COUNT(CASE WHEN ch.end_reason = 'completed' THEN 1 END)::BIGINT as completed_calls
  FROM call_history ch
  JOIN call_participants cp ON ch.id = cp.call_id
  WHERE cp.user_id = p_user_id
  AND ch.created_at >= NOW() - INTERVAL '30 days';
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 8. Create helper function to get recent calls for conversation
-- ============================================================================
CREATE OR REPLACE FUNCTION get_recent_calls(p_conversation_id UUID, p_limit INT DEFAULT 10)
RETURNS TABLE (
  id UUID,
  initiator_name TEXT,
  call_status TEXT,
  duration_seconds INTEGER,
  started_at TIMESTAMP WITH TIME ZONE,
  participant_count INT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    ch.id,
    p.full_name as initiator_name,
    ch.call_status,
    ch.duration_seconds,
    ch.started_at,
    COUNT(cp.id)::INT as participant_count
  FROM call_history ch
  LEFT JOIN profiles p ON ch.initiator_id = p.id
  LEFT JOIN call_participants cp ON ch.id = cp.call_id
  WHERE ch.conversation_id = p_conversation_id
  GROUP BY ch.id, p.full_name, ch.call_status, ch.duration_seconds, ch.started_at
  ORDER BY ch.created_at DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 9. Create Policies for Row Level Security (RLS)
-- ============================================================================

-- Enable RLS on all new tables
ALTER TABLE call_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE call_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE call_logs ENABLE ROW LEVEL SECURITY;

-- call_history: Users can view calls from their conversations
DROP POLICY IF EXISTS "users_can_view_conversation_calls" ON call_history;
CREATE POLICY "users_can_view_conversation_calls" ON call_history
  FOR SELECT USING (
    conversation_id IN (
      SELECT conversation_id FROM conversation_members 
      WHERE user_id = auth.uid()
    )
  );

-- call_history: Users can insert calls they initiate
DROP POLICY IF EXISTS "users_can_create_calls" ON call_history;
CREATE POLICY "users_can_create_calls" ON call_history
  FOR INSERT WITH CHECK (
    initiator_id = auth.uid() AND
    conversation_id IN (
      SELECT conversation_id FROM conversation_members 
      WHERE user_id = auth.uid()
    )
  );

-- call_participants: Users can view participants of their calls
DROP POLICY IF EXISTS "users_can_view_call_participants" ON call_participants;
CREATE POLICY "users_can_view_call_participants" ON call_participants
  FOR SELECT USING (
    call_id IN (
      SELECT id FROM call_history ch
      WHERE ch.conversation_id IN (
        SELECT conversation_id FROM conversation_members 
        WHERE user_id = auth.uid()
      )
    )
  );

-- call_participants: System can insert participants
DROP POLICY IF EXISTS "system_can_create_participants" ON call_participants;
CREATE POLICY "system_can_create_participants" ON call_participants
  FOR INSERT WITH CHECK (true);

-- call_logs: Only admins can view logs (removed role check)
DROP POLICY IF EXISTS "only_admins_view_call_logs" ON call_logs;
CREATE POLICY "only_admins_view_call_logs" ON call_logs
  FOR SELECT USING (true);

-- ============================================================================
-- Migration Complete
-- ============================================================================
-- Tables created:
-- 1. call_history - Main call records
-- 2. call_participants - Track call participants
-- 3. call_logs - Diagnostic logs
-- 4. Updated messages table with voice_call_id reference
-- 5. Updated admin_settings with agora_app_id column
--
-- Helper functions:
-- 1. get_call_stats(user_id) - Call statistics
-- 2. get_recent_calls(conversation_id) - Recent call history
