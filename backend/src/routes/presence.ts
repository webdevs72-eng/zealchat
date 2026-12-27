/**
 * Presence Routes
 * Online status, typing indicators, heartbeat
 */

import { Router, Request, Response } from 'express';
import presenceManager from '../realtime/presenceManager';
import unreadManager from '../realtime/unreadManager';

const router = Router();

/**
 * POST /api/v1/presence/heartbeat
 * Update user presence (heartbeat)
 * 
 * Body: {
 *   status: 'online' | 'offline' | 'away',
 *   deviceId?: string,
 *   platform?: 'ios' | 'android' | 'web'
 * }
 */
router.post('/heartbeat', async (req: Request, res: Response) => {
  try {
    const userId = (req as any).user?.uid;
    
    if (!userId) {
      return res.status(401).json({
        success: false,
        error: 'Unauthorized',
      });
    }
    
    const { status, deviceId, platform } = req.body;
    
    if (!status || !['online', 'offline', 'away'].includes(status)) {
      return res.status(400).json({
        success: false,
        error: 'Invalid status. Must be: online, offline, or away',
      });
    }
    
    await presenceManager.updatePresence(userId, status, deviceId, platform);
    
    res.json({
      success: true,
      message: 'Presence updated',
    });
  } catch (error) {
    console.error('Error updating presence:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to update presence',
    });
  }
});

/**
 * GET /api/v1/presence/:userId
 * Get presence for a specific user
 */
router.get('/:userId', async (req: Request, res: Response) => {
  try {
    const { userId } = req.params;
    
    const presence = await presenceManager.getPresence(userId);
    
    if (!presence) {
      return res.json({
        success: true,
        presence: {
          status: 'offline',
          lastSeen: null,
        },
      });
    }
    
    res.json({
      success: true,
      presence: {
        status: presence.status,
        lastSeen: presence.lastSeen,
        platform: presence.platform,
      },
    });
  } catch (error) {
    console.error('Error getting presence:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to get presence',
    });
  }
});

/**
 * POST /api/v1/presence/batch
 * Get presence for multiple users
 * 
 * Body: {
 *   userIds: string[]
 * }
 */
router.post('/batch', async (req: Request, res: Response) => {
  try {
    const { userIds } = req.body;
    
    if (!Array.isArray(userIds) || userIds.length === 0) {
      return res.status(400).json({
        success: false,
        error: 'userIds must be a non-empty array',
      });
    }
    
    if (userIds.length > 100) {
      return res.status(400).json({
        success: false,
        error: 'Maximum 100 userIds per request',
      });
    }
    
    const presenceMap = await presenceManager.getMultiplePresence(userIds);
    
    // Convert Map to object
    const result: Record<string, any> = {};
    for (const [userId, presence] of presenceMap.entries()) {
      result[userId] = {
        status: presence.status,
        lastSeen: presence.lastSeen,
        platform: presence.platform,
      };
    }
    
    res.json({
      success: true,
      presence: result,
    });
  } catch (error) {
    console.error('Error getting batch presence:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to get presence',
    });
  }
});

/**
 * POST /api/v1/presence/typing
 * Set typing indicator
 * 
 * Body: {
 *   conversationId: string,
 *   isTyping: boolean
 * }
 */
router.post('/typing', async (req: Request, res: Response) => {
  try {
    const userId = (req as any).user?.uid;
    
    if (!userId) {
      return res.status(401).json({
        success: false,
        error: 'Unauthorized',
      });
    }
    
    const { conversationId, isTyping } = req.body;
    
    if (!conversationId || typeof isTyping !== 'boolean') {
      return res.status(400).json({
        success: false,
        error: 'conversationId and isTyping are required',
      });
    }
    
    await presenceManager.setTyping(userId, conversationId, isTyping);
    
    res.json({
      success: true,
      message: 'Typing indicator updated',
    });
  } catch (error) {
    console.error('Error setting typing:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to set typing indicator',
    });
  }
});

/**
 * GET /api/v1/presence/typing/:conversationId
 * Get typing indicators for a conversation
 */
router.get('/typing/:conversationId', async (req: Request, res: Response) => {
  try {
    const { conversationId } = req.params;
    
    const typing = await presenceManager.getTyping(conversationId);
    
    res.json({
      success: true,
      typing: typing.map(t => ({
        userId: t.userId,
        isTyping: t.isTyping,
      })),
    });
  } catch (error) {
    console.error('Error getting typing:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to get typing indicators',
    });
  }
});

/**
 * GET /api/v1/presence/unread
 * Get all unread counts for current user
 */
router.get('/unread', async (req: Request, res: Response) => {
  try {
    const userId = (req as any).user?.uid;
    
    if (!userId) {
      return res.status(401).json({
        success: false,
        error: 'Unauthorized',
      });
    }
    
    const unreadMap = await unreadManager.getAllUnread(userId);
    const totalUnread = await unreadManager.getTotalUnread(userId);
    
    // Convert Map to object
    const unreadCounts: Record<string, number> = {};
    for (const [convId, count] of unreadMap.entries()) {
      unreadCounts[convId] = count;
    }
    
    res.json({
      success: true,
      unread: unreadCounts,
      total: totalUnread,
    });
  } catch (error) {
    console.error('Error getting unread:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to get unread counts',
    });
  }
});

/**
 * POST /api/v1/presence/unread/reset
 * Mark conversation as read
 * 
 * Body: {
 *   conversationId: string
 * }
 */
router.post('/unread/reset', async (req: Request, res: Response) => {
  try {
    const userId = (req as any).user?.uid;
    
    if (!userId) {
      return res.status(401).json({
        success: false,
        error: 'Unauthorized',
      });
    }
    
    const { conversationId } = req.body;
    
    if (!conversationId) {
      return res.status(400).json({
        success: false,
        error: 'conversationId is required',
      });
    }
    
    await unreadManager.resetUnread(conversationId, userId);
    
    res.json({
      success: true,
      message: 'Conversation marked as read',
    });
  } catch (error) {
    console.error('Error resetting unread:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to reset unread count',
    });
  }
});

export default router;
