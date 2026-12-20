/**
 * Notifications Routes
 * Push notification operations - announcements, merchant applications
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import notification functions
import { sendAnnouncement } from '../notifications/sendAnnouncement';

const router = Router();

/**
 * POST /api/v1/notifications/announcement
 * Send announcement to users (admin)
 */
router.post('/announcement', convertCallableToExpress(sendAnnouncement));

/**
 * POST /api/v1/notifications/sendAnnouncement
 * Send announcement (Flutter legacy route)
 */
router.post('/sendAnnouncement', convertCallableToExpress(sendAnnouncement));

// Note: Some notification functions are Firestore triggers (onWrite, onCreate)
// - sendBillPaymentNotifications: triggered on transaction creation
// - sendDepositNotifications: triggered on deposit success
// - sendMerchantApplicationNotifications: triggered on application status change
// - sendUserRegistrationNotifications: triggered on user registration
// These will be converted to webhooks separately

// Note: Scheduled functions (pubsub.schedule)
// - checkVTUBalanceScheduled: scheduled balance check
// - processScheduledAnnouncements: process scheduled announcements
// These will be handled via cron jobs on VPS

export default router;
