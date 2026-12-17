import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

/**
 * Send FCM notifications when a new order is created
 * 
 * Notifications sent to:
 * 1. Buyer - Order confirmation
 * 2. Merchant - New order alert
 * 3. Admin (if enabled) - New order notification
 */
export const onOrderCreated = functions
  // .region() removed for Express compatibility
  .firestore
  .document('orders/{orderId}')
  .onCreate(async (snap: any, context: any) => {
    try {
      const orderId = context.params.orderId;
      const orderData = snap.data();
      
      const userId = orderData.user_id;
      const merchantId = orderData.merchant_id;
      const productName = orderData.product_name;
      const quantity = orderData.quantity;
      const totalAmount = orderData.total_amount;
      
      console.log(`📦 [ORDER NOTIFICATION] New order ${orderId} - User: ${userId}, Merchant: ${merchantId}`);
      
      // ============================================================================
      // 1. SEND NOTIFICATION TO BUYER
      // ============================================================================
      try {
        const buyerDoc = await db.collection('users').doc(userId).get();
        
        if (buyerDoc.exists) {
          const buyerData = buyerDoc.data()!;
          const buyerToken = buyerData.fcm_token;
          
          if (buyerToken) {
            const buyerMessage = {
              token: buyerToken,
              notification: {
                title: '✅ Order Confirmed',
                body: `Your order for ${quantity}x ${productName} has been placed successfully!`,
              },
              data: {
                type: 'order_created',
                order_id: orderId,
                click_action: 'FLUTTER_NOTIFICATION_CLICK',
              },
              android: {
                priority: 'high' as const,
                notification: {
                  channelId: 'orders',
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
            
            await messaging.send(buyerMessage);
            console.log(`✅ [ORDER NOTIFICATION] Sent to buyer ${userId}`);
          } else {
            console.log(`⚠️ [ORDER NOTIFICATION] Buyer ${userId} has no FCM token`);
          }
        }
      } catch (error) {
        console.error('❌ [ORDER NOTIFICATION] Error sending to buyer:', error);
      }
      
      // ============================================================================
      // 2. SEND NOTIFICATION TO MERCHANT
      // ============================================================================
      try {
        const merchantDoc = await db.collection('merchants').doc(merchantId).get();
        
        if (merchantDoc.exists) {
          const merchantData = merchantDoc.data()!;
          const merchantUserId = merchantData.user_id;
          
          if (merchantUserId) {
            const merchantUserDoc = await db.collection('users').doc(merchantUserId).get();
            
            if (merchantUserDoc.exists) {
              const merchantUserData = merchantUserDoc.data()!;
              const merchantToken = merchantUserData.fcm_token;
              
              // Get buyer phone from the already fetched buyerDoc
              const buyerDoc = await db.collection('users').doc(userId).get();
              const buyerPhone = buyerDoc.exists ? (buyerDoc.data()!.phone_number || 'A customer') : 'A customer';
              
              if (merchantToken) {
                const merchantMessage = {
                  token: merchantToken,
                  notification: {
                    title: '🎉 New Order Received!',
                    body: `${buyerPhone} ordered ${quantity}x ${productName} for ₦${totalAmount.toFixed(2)}`,
                  },
                  data: {
                    type: 'merchant_new_order',
                    order_id: orderId,
                    buyer_id: userId,
                    click_action: 'FLUTTER_NOTIFICATION_CLICK',
                  },
                  android: {
                    priority: 'high' as const,
                    notification: {
                      channelId: 'merchant_orders',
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
                
                await messaging.send(merchantMessage);
                console.log(`✅ [ORDER NOTIFICATION] Sent to merchant user ${merchantUserId}`);
              } else {
                console.log(`⚠️ [ORDER NOTIFICATION] Merchant user ${merchantUserId} has no FCM token`);
              }
            }
          }
        }
      } catch (error) {
        console.error('❌ [ORDER NOTIFICATION] Error sending to merchant:', error);
      }
      
      // ============================================================================
      // 3. SEND NOTIFICATION TO ADMINS (USING TOPIC SUBSCRIPTION)
      // ============================================================================
      try {
        // Get merchant business name for the notification
        const merchantDoc = await db.collection('merchants').doc(merchantId).get();
        const merchantBusinessName = merchantDoc.exists 
          ? (merchantDoc.data()!.business_name || 'A merchant')
          : 'A merchant';
        
        // Get buyer phone
        const buyerUserDoc = await db.collection('users').doc(userId).get();
        const buyerPhone = buyerUserDoc.exists ? (buyerUserDoc.data()!.phone_number || 'A customer') : 'A customer';
        
        // Send to FCM topic 'admin_order_notifications'
        // Admins subscribe/unsubscribe to this topic when they toggle the preference
        const topicMessage = {
          topic: 'admin_order_notifications',
          notification: {
            title: '🛍️ New Order Alert',
            body: `${merchantBusinessName} received an order for ₦${totalAmount.toFixed(2)} from ${buyerPhone}`,
          },
          data: {
            type: 'admin_new_order',
            order_id: orderId,
            merchant_id: merchantId,
            buyer_id: userId,
            click_action: 'FLUTTER_NOTIFICATION_CLICK',
          },
          android: {
            priority: 'normal' as const,
            notification: {
              channelId: 'admin_alerts',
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
        
        await messaging.send(topicMessage);
        console.log(`✅ [ORDER NOTIFICATION] Sent to topic 'admin_order_notifications'`);
      } catch (error) {
        console.error('❌ [ORDER NOTIFICATION] Error sending to admin topic:', error);
      }
      
      return null;
    } catch (error) {
      console.error('❌ [ORDER NOTIFICATION] Error:', error);
      return null;
    }
  });


