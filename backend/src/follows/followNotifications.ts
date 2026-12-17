import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

// Rate limiting: Track last notification time per user-merchant pair
const notificationCache = new Map<string, number>();
const RATE_LIMIT_SECONDS = 60; // Don't send another notification within 60 seconds

/**
 * Send FCM notification to merchant when followed
 * Includes spam protection to prevent notification abuse
 */
export const onMerchantFollowed = functions
  // .region() removed for Express compatibility
  .firestore
  .document('merchant_follows/{followId}')
  .onCreate(async (snap: any, context: any) => {
    try {
      const followData = snap.data();
      const userId = followData.user_id;
      const merchantId = followData.merchant_id;
      
      console.log(`📢 [FOLLOW NOTIFICATION] User ${userId} followed merchant ${merchantId}`);
      
      // Rate limiting check
      const cacheKey = `${userId}_${merchantId}_follow`;
      const lastNotificationTime = notificationCache.get(cacheKey) || 0;
      const now = Date.now();
      
      if (now - lastNotificationTime < RATE_LIMIT_SECONDS * 1000) {
        console.log(`⏱️ [FOLLOW NOTIFICATION] Rate limited - last notification was ${(now - lastNotificationTime) / 1000}s ago`);
        return null;
      }
      
      // Update cache
      notificationCache.set(cacheKey, now);
      
      // Get user details (phone number)
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        console.log(`❌ [FOLLOW NOTIFICATION] User ${userId} not found`);
        return null;
      }
      
      const userData = userDoc.data();
      const userPhone = userData?.phone_number || 'A user';
      
      // Get merchant details
      const merchantDoc = await db.collection('merchants').doc(merchantId).get();
      if (!merchantDoc.exists) {
        console.log(`❌ [FOLLOW NOTIFICATION] Merchant ${merchantId} not found`);
        return null;
      }
      
      const merchantData = merchantDoc.data();
      const merchantUserId = merchantData?.user_id;
      const storeName = merchantData?.business_name || 'your store';
      
      if (!merchantUserId) {
        console.log(`❌ [FOLLOW NOTIFICATION] Merchant ${merchantId} has no user_id`);
        return null;
      }
      
      // Get merchant's FCM token
      const merchantUserDoc = await db.collection('users').doc(merchantUserId).get();
      if (!merchantUserDoc.exists) {
        console.log(`❌ [FOLLOW NOTIFICATION] Merchant user ${merchantUserId} not found`);
        return null;
      }
      
      const merchantUserData = merchantUserDoc.data();
      const fcmToken = merchantUserData?.fcm_token;
      
      if (!fcmToken) {
        console.log(`⚠️ [FOLLOW NOTIFICATION] Merchant user ${merchantUserId} has no FCM token`);
        return null;
      }
      
      // Send notification
      const message = {
        token: fcmToken,
        notification: {
          title: '🎉 New Follower!',
          body: `${userPhone} followed ${storeName}. Upload more products to reach all users!`,
        },
        data: {
          type: 'merchant_followed',
          user_id: userId,
          merchant_id: merchantId,
          user_phone: userPhone,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'normal' as const,
          notification: {
            channelId: 'merchant_updates',
            sound: 'default',
            priority: 'default' as const,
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
      console.log(`✅ [FOLLOW NOTIFICATION] Sent to merchant user ${merchantUserId}`);
      
      return null;
    } catch (error) {
      console.error('❌ [FOLLOW NOTIFICATION] Error:', error);
      return null;
    }
  });

/**
 * Send FCM notification to merchant when unfollowed
 * Includes spam protection to prevent notification abuse
 */
export const onMerchantUnfollowed = functions
  // .region() removed for Express compatibility
  .firestore
  .document('merchant_follows/{followId}')
  .onDelete(async (snap: any, context: any) => {
    try {
      const followData = snap.data();
      const userId = followData.user_id;
      const merchantId = followData.merchant_id;
      
      console.log(`📢 [UNFOLLOW NOTIFICATION] User ${userId} unfollowed merchant ${merchantId}`);
      
      // Rate limiting check
      const cacheKey = `${userId}_${merchantId}_unfollow`;
      const lastNotificationTime = notificationCache.get(cacheKey) || 0;
      const now = Date.now();
      
      if (now - lastNotificationTime < RATE_LIMIT_SECONDS * 1000) {
        console.log(`⏱️ [UNFOLLOW NOTIFICATION] Rate limited - last notification was ${(now - lastNotificationTime) / 1000}s ago`);
        return null;
      }
      
      // Update cache
      notificationCache.set(cacheKey, now);
      
      // Get user details (phone number)
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        console.log(`❌ [UNFOLLOW NOTIFICATION] User ${userId} not found`);
        return null;
      }
      
      const userData = userDoc.data();
      const userPhone = userData?.phone_number || 'A user';
      
      // Get merchant details
      const merchantDoc = await db.collection('merchants').doc(merchantId).get();
      if (!merchantDoc.exists) {
        console.log(`❌ [UNFOLLOW NOTIFICATION] Merchant ${merchantId} not found`);
        return null;
      }
      
      const merchantData = merchantDoc.data();
      const merchantUserId = merchantData?.user_id;
      const storeName = merchantData?.business_name || 'your store';
      
      if (!merchantUserId) {
        console.log(`❌ [UNFOLLOW NOTIFICATION] Merchant ${merchantId} has no user_id`);
        return null;
      }
      
      // Get merchant's FCM token
      const merchantUserDoc = await db.collection('users').doc(merchantUserId).get();
      if (!merchantUserDoc.exists) {
        console.log(`❌ [UNFOLLOW NOTIFICATION] Merchant user ${merchantUserId} not found`);
        return null;
      }
      
      const merchantUserData = merchantUserDoc.data();
      const fcmToken = merchantUserData?.fcm_token;
      
      if (!fcmToken) {
        console.log(`⚠️ [UNFOLLOW NOTIFICATION] Merchant user ${merchantUserId} has no FCM token`);
        return null;
      }
      
      // Send notification
      const message = {
        token: fcmToken,
        notification: {
          title: '😔 Follower Lost',
          body: `${userPhone} unfollowed ${storeName}. Upload quality products to win them back!`,
        },
        data: {
          type: 'merchant_unfollowed',
          user_id: userId,
          merchant_id: merchantId,
          user_phone: userPhone,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'normal' as const,
          notification: {
            channelId: 'merchant_updates',
            sound: 'default',
            priority: 'default' as const,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
            },
          },
        },
      };
      
      await messaging.send(message);
      console.log(`✅ [UNFOLLOW NOTIFICATION] Sent to merchant user ${merchantUserId}`);
      
      return null;
    } catch (error) {
      console.error('❌ [UNFOLLOW NOTIFICATION] Error:', error);
      return null;
    }
  });

/**
 * Notify all followers when a merchant creates a new product
 * Sends FCM notification to followers about the new product
 */
export const onProductCreated = functions
  // .region() removed for Express compatibility
  .firestore
  .document('products/{productId}')
  .onCreate(async (snap: any, context: any) => {
    try {
      const productData = snap.data();
      const productId = context.params.productId;
      const merchantId = productData.merchant_id;
      const productName = productData.name || 'New Product';
      const productPrice = productData.price || 0;
      const productImage = productData.images?.[0] || null;
      
      console.log(`🛍️ [PRODUCT NOTIFICATION] Product ${productId} created by merchant ${merchantId}`);
      
      // Skip if product is not active/published
      if (!productData.is_active) {
        console.log(`⏭️ [PRODUCT NOTIFICATION] Product ${productId} is not active, skipping notification`);
        return null;
      }
      
      // Get merchant details
      const merchantDoc = await db.collection('merchants').doc(merchantId).get();
      if (!merchantDoc.exists) {
        console.log(`❌ [PRODUCT NOTIFICATION] Merchant ${merchantId} not found`);
        return null;
      }
      
      const merchantData = merchantDoc.data();
      const storeName = merchantData?.business_name || 'A store';
      
      // Get all followers of this merchant
      const followersSnapshot = await db
        .collection('merchant_follows')
        .where('merchant_id', '==', merchantId)
        .get();
      
      if (followersSnapshot.empty) {
        console.log(`📭 [PRODUCT NOTIFICATION] No followers for merchant ${merchantId}`);
        return null;
      }
      
      console.log(`👥 [PRODUCT NOTIFICATION] Found ${followersSnapshot.size} followers`);
      
      // Batch notifications - get all follower FCM tokens
      const followerUserIds = followersSnapshot.docs.map(doc => doc.data().user_id);
      
      // Get FCM tokens for all followers (batch get)
      const userDocs = await Promise.all(
        followerUserIds.map(userId => db.collection('users').doc(userId).get())
      );
      
      const tokens: string[] = [];
      const validUserIds: string[] = [];
      
      userDocs.forEach((userDoc, index) => {
        if (userDoc.exists) {
          const userData = userDoc.data();
          const fcmToken = userData?.fcm_token;
          
          if (fcmToken) {
            tokens.push(fcmToken);
            validUserIds.push(followerUserIds[index]);
          }
        }
      });
      
      if (tokens.length === 0) {
        console.log(`⚠️ [PRODUCT NOTIFICATION] No valid FCM tokens found`);
        return null;
      }
      
      console.log(`📱 [PRODUCT NOTIFICATION] Sending to ${tokens.length} devices`);
      
      // Create notification message
      const message = {
        notification: {
          title: `🎉 ${storeName} has a new product!`,
          body: `${productName} - ₦${productPrice.toFixed(2)}. Check it out now!`,
        },
        data: {
          type: 'new_product',
          merchant_id: merchantId,
          product_id: productId,
          product_name: productName,
          product_price: productPrice.toString(),
          store_name: storeName,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
          route: `/product/${productId}`,
        },
        android: {
          priority: 'high' as const,
          notification: {
            channelId: 'merchant_new_products',
            sound: 'default',
            priority: 'high' as const,
            imageUrl: productImage || undefined,
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
              'mutable-content': 1,
            },
          },
          fcmOptions: {
            imageUrl: productImage || undefined,
          },
        },
      };
      
      // Send multicast message (up to 500 tokens per batch)
      const batchSize = 500;
      let successCount = 0;
      let failureCount = 0;
      
      for (let i = 0; i < tokens.length; i += batchSize) {
        const batchTokens = tokens.slice(i, i + batchSize);
        
        try {
          const response = await messaging.sendEachForMulticast({
            tokens: batchTokens,
            ...message,
          });
          
          successCount += response.successCount;
          failureCount += response.failureCount;
          
          // Log failed tokens for cleanup
          if (response.failureCount > 0) {
            response.responses.forEach((resp, idx) => {
              if (!resp.success) {
                console.error(`❌ [PRODUCT NOTIFICATION] Failed for token ${batchTokens[idx]}: ${resp.error?.message}`);
                
                // If token is invalid, we could remove it from the user document
                // but we'll leave that for a separate cleanup function
              }
            });
          }
        } catch (error) {
          console.error(`❌ [PRODUCT NOTIFICATION] Batch error:`, error);
          failureCount += batchTokens.length;
        }
      }
      
      console.log(`✅ [PRODUCT NOTIFICATION] Sent successfully to ${successCount}/${tokens.length} devices (${failureCount} failures)`);
      
      // Create notification records for in-app notification center
      const batch = db.batch();
      const now = admin.firestore.FieldValue.serverTimestamp();
      
      validUserIds.forEach(userId => {
        const notificationRef = db.collection('users').doc(userId).collection('notifications').doc();
        batch.set(notificationRef, {
          type: 'new_product',
          title: `${storeName} has a new product!`,
          body: `${productName} - ₦${productPrice.toFixed(2)}`,
          merchant_id: merchantId,
          product_id: productId,
          product_name: productName,
          product_image: productImage,
          is_read: false,
          created_at: now,
          data: {
            route: `/product/${productId}`,
          },
        });
      });
      
      await batch.commit();
      console.log(`📝 [PRODUCT NOTIFICATION] Created ${validUserIds.length} in-app notifications`);
      
      return null;
    } catch (error) {
      console.error('❌ [PRODUCT NOTIFICATION] Error:', error);
      return null;
    }
  });


