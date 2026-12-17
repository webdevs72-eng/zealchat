import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

/**
 * Send FCM notification to merchant when a customer leaves a product review
 * Triggers on: products/{productId}/reviews/{reviewId} onCreate
 */
export const onProductReviewCreated = functions
  // .region() removed for Express compatibility
  .firestore
  .document('products/{productId}/reviews/{reviewId}')
  .onCreate(async (snap: any, context: any) => {
    try {
      const reviewData = snap.data();
      const reviewId = context.params.reviewId;
      const productId = context.params.productId;
      const merchantId = reviewData.merchant_id;
      const userId = reviewData.user_id;
      const rating = reviewData.rating || 0;
      const comment = reviewData.comment || '';
      
      console.log(`⭐ [REVIEW NOTIFICATION] Product review ${reviewId} created for product ${productId}`);
      
      // Get product details
      const productDoc = await db.collection('products').doc(productId).get();
      if (!productDoc.exists) {
        console.log(`❌ [REVIEW NOTIFICATION] Product ${productId} not found`);
        return null;
      }
      
      const productData = productDoc.data();
      const productName = productData?.name || 'your product';
      
      // Get reviewer details
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        console.log(`❌ [REVIEW NOTIFICATION] User ${userId} not found`);
        return null;
      }
      
      const userData = userDoc.data();
      const reviewerName = userData?.full_name || userData?.username || 'A customer';
      
      // Get merchant details
      const merchantDoc = await db.collection('merchants').doc(merchantId).get();
      if (!merchantDoc.exists) {
        console.log(`❌ [REVIEW NOTIFICATION] Merchant ${merchantId} not found`);
        return null;
      }
      
      const merchantData = merchantDoc.data();
      const merchantUserId = merchantData?.user_id;
      
      if (!merchantUserId) {
        console.log(`❌ [REVIEW NOTIFICATION] Merchant ${merchantId} has no user_id`);
        return null;
      }
      
      // Get merchant's FCM token
      const merchantUserDoc = await db.collection('users').doc(merchantUserId).get();
      if (!merchantUserDoc.exists) {
        console.log(`❌ [REVIEW NOTIFICATION] Merchant user ${merchantUserId} not found`);
        return null;
      }
      
      const merchantUserData = merchantUserDoc.data();
      const fcmToken = merchantUserData?.fcm_token;
      
      if (!fcmToken) {
        console.log(`⚠️ [REVIEW NOTIFICATION] Merchant user ${merchantUserId} has no FCM token`);
        return null;
      }
      
      // Create star rating display
      const stars = '⭐'.repeat(rating);
      
      // Send FCM notification
      const message = {
        token: fcmToken,
        notification: {
          title: `${stars} New Review on ${productName}!`,
          body: comment 
            ? `${reviewerName}: "${comment.substring(0, 100)}${comment.length > 100 ? '...' : ''}"`
            : `${reviewerName} left a ${rating}-star review`,
        },
        data: {
          type: 'product_review',
          product_id: productId,
          review_id: reviewId,
          merchant_id: merchantId,
          reviewer_id: userId,
          rating: rating.toString(),
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
          route: `/product/${productId}`,
        },
        android: {
          priority: 'high' as const,
          notification: {
            channelId: 'merchant_reviews',
            sound: 'default',
            priority: 'high' as const,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };
      
      await messaging.send(message);
      console.log(`✅ [REVIEW NOTIFICATION] Sent product review notification to merchant user ${merchantUserId}`);
      
      // Create in-app notification
      await db.collection('users').doc(merchantUserId).collection('notifications').add({
        type: 'product_review',
        title: `${stars} New Review on ${productName}`,
        body: comment 
          ? `${reviewerName}: "${comment.substring(0, 100)}${comment.length > 100 ? '...' : ''}"`
          : `${reviewerName} left a ${rating}-star review`,
        product_id: productId,
        review_id: reviewId,
        reviewer_id: userId,
        rating: rating,
        is_read: false,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        data: {
          route: `/product/${productId}`,
        },
      });
      
      return null;
    } catch (error) {
      console.error('❌ [REVIEW NOTIFICATION] Error:', error);
      return null;
    }
  });

/**
 * Send FCM notification to merchant when a customer leaves a store review
 * Triggers on: merchants/{merchantId}/reviews/{reviewId} onCreate
 */
export const onStoreReviewCreated = functions
  // .region() removed for Express compatibility
  .firestore
  .document('merchants/{merchantId}/reviews/{reviewId}')
  .onCreate(async (snap: any, context: any) => {
    try {
      const reviewData = snap.data();
      const reviewId = context.params.reviewId;
      const merchantId = context.params.merchantId;
      const userId = reviewData.user_id;
      const rating = reviewData.rating || 0;
      const comment = reviewData.comment || '';
      
      console.log(`🏪 [STORE REVIEW NOTIFICATION] Store review ${reviewId} created for merchant ${merchantId}`);
      
      // Get reviewer details
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        console.log(`❌ [STORE REVIEW NOTIFICATION] User ${userId} not found`);
        return null;
      }
      
      const userData = userDoc.data();
      const reviewerName = userData?.full_name || userData?.username || 'A customer';
      
      // Get merchant details
      const merchantDoc = await db.collection('merchants').doc(merchantId).get();
      if (!merchantDoc.exists) {
        console.log(`❌ [STORE REVIEW NOTIFICATION] Merchant ${merchantId} not found`);
        return null;
      }
      
      const merchantData = merchantDoc.data();
      const merchantUserId = merchantData?.user_id;
      const storeName = merchantData?.business_name || 'your store';
      
      if (!merchantUserId) {
        console.log(`❌ [STORE REVIEW NOTIFICATION] Merchant ${merchantId} has no user_id`);
        return null;
      }
      
      // Get merchant's FCM token
      const merchantUserDoc = await db.collection('users').doc(merchantUserId).get();
      if (!merchantUserDoc.exists) {
        console.log(`❌ [STORE REVIEW NOTIFICATION] Merchant user ${merchantUserId} not found`);
        return null;
      }
      
      const merchantUserData = merchantUserDoc.data();
      const fcmToken = merchantUserData?.fcm_token;
      
      if (!fcmToken) {
        console.log(`⚠️ [STORE REVIEW NOTIFICATION] Merchant user ${merchantUserId} has no FCM token`);
        return null;
      }
      
      // Create star rating display
      const stars = '⭐'.repeat(rating);
      
      // Send FCM notification
      const message = {
        token: fcmToken,
        notification: {
          title: `${stars} New Store Review for ${storeName}!`,
          body: comment 
            ? `${reviewerName}: "${comment.substring(0, 100)}${comment.length > 100 ? '...' : ''}"`
            : `${reviewerName} left a ${rating}-star review on your store`,
        },
        data: {
          type: 'store_review',
          merchant_id: merchantId,
          review_id: reviewId,
          reviewer_id: userId,
          rating: rating.toString(),
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
          route: `/profile/merchant/reviews`,
        },
        android: {
          priority: 'high' as const,
          notification: {
            channelId: 'merchant_reviews',
            sound: 'default',
            priority: 'high' as const,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };
      
      await messaging.send(message);
      console.log(`✅ [STORE REVIEW NOTIFICATION] Sent store review notification to merchant user ${merchantUserId}`);
      
      // Create in-app notification
      await db.collection('users').doc(merchantUserId).collection('notifications').add({
        type: 'store_review',
        title: `${stars} New Store Review`,
        body: comment 
          ? `${reviewerName}: "${comment.substring(0, 100)}${comment.length > 100 ? '...' : ''}"`
          : `${reviewerName} left a ${rating}-star review on your store`,
        merchant_id: merchantId,
        review_id: reviewId,
        reviewer_id: userId,
        rating: rating,
        is_read: false,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        data: {
          route: `/profile/merchant/reviews`,
        },
      });
      
      return null;
    } catch (error) {
      console.error('❌ [STORE REVIEW NOTIFICATION] Error:', error);
      return null;
    }
  });


