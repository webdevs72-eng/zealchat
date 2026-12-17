import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import * as bcrypt from 'bcryptjs';

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

interface PlaceOrderRequest {
  productId: string;
  merchantId: string;
  quantity: number;
  unitPrice: number;
  totalAmount: number;
  deliveryFee: number;
  discountAmount?: number;
  couponId?: string;
  customerNotes?: string;
  shippingAddressId?: string;
  pin: string; // 4-digit PIN for verification
}

/**
 * Place an order with PIN verification
 * 
 * Flow:
 * 1. Verify PIN
 * 2. Check wallet balance
 * 3. Create order document
 * 4. Deduct from buyer wallet
 * 5. Add to merchant wallet
 * 6. Update coupon usage (if applicable)
 * 7. Update product stock
 * 
 * @param productId - Product being purchased
 * @param merchantId - Merchant ID
 * @param quantity - Quantity ordered
 * @param unitPrice - Price per unit
 * @param totalAmount - Total amount (including delivery, after discount)
 * @param deliveryFee - Delivery fee
 * @param discountAmount - Discount applied (if any)
 * @param couponId - Coupon ID (if used)
 * @param customerNotes - Customer notes
 * @param shippingAddressId - Shipping address ID
 * @param pin - 4-digit PIN for authentication
 */
export const placeOrder = functions
  // .region() removed for Express compatibility
  .https
  .onCall(async (data: PlaceOrderRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to place an order'
      );
    }

    const userId = context.auth.uid;
    console.log(`📦 [PLACE ORDER] User ${userId} placing order for product ${data.productId}`);

    // ============================================================================
    // 2. INPUT VALIDATION
    // ============================================================================
    if (!data.productId || !data.merchantId || !data.quantity || !data.unitPrice || !data.totalAmount || !data.pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Missing required fields: productId, merchantId, quantity, unitPrice, totalAmount, pin'
      );
    }

    if (data.quantity <= 0) {
      throw new functions.https.HttpsError('invalid-argument', 'Quantity must be greater than 0');
    }

    if (data.totalAmount <= 0) {
      throw new functions.https.HttpsError('invalid-argument', 'Total amount must be greater than 0');
    }

    if (!/^\d{4}$/.test(data.pin)) {
      throw new functions.https.HttpsError('invalid-argument', 'PIN must be exactly 4 digits');
    }

    // ============================================================================
    // 3. PIN VERIFICATION
    // ============================================================================
    console.log(`🔐 [PLACE ORDER] Verifying PIN for user ${userId}`);
    
    try {
      const userDoc = await db.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'User not found');
      }

      const userData = userDoc.data()!;
      const storedPinHash = userData.pin_hash;

      if (!storedPinHash) {
        throw new functions.https.HttpsError('failed-precondition', 'Please set up your PIN first');
      }

      // Verify PIN using bcrypt (same method as setPIN)
      const isPinValid = await bcrypt.compare(data.pin, storedPinHash);
      
      if (!isPinValid) {
        console.log(`❌ [PLACE ORDER] Invalid PIN for user ${userId}`);
        throw new functions.https.HttpsError('permission-denied', 'Invalid PIN');
      }

      console.log(`✅ [PLACE ORDER] PIN verified for user ${userId}`);
    } catch (error: any) {
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      console.error('❌ [PLACE ORDER] PIN verification error:', error);
      throw new functions.https.HttpsError('internal', 'Failed to verify PIN');
    }

    // ============================================================================
    // 4. FETCH REQUIRED DATA
    // ============================================================================
    console.log(`📊 [PLACE ORDER] Fetching product, merchant, and wallet data`);

    const [productDoc, merchantDoc, buyerWalletDoc] = await Promise.all([
      db.collection('products').doc(data.productId).get(),
      db.collection('merchants').doc(data.merchantId).get(),
      db.collection('wallet_balances').doc(userId).get(),
    ]);

    // Validate product exists
    if (!productDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Product not found');
    }

    const product = productDoc.data()!;

    // Validate merchant exists
    if (!merchantDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Merchant not found');
    }

    // Validate product is active
    if (!product.is_active) {
      throw new functions.https.HttpsError('failed-precondition', 'Product is no longer available');
    }

    // Check stock availability
    if (product.stock_quantity < data.quantity) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Insufficient stock. Only ${product.stock_quantity} items available`
      );
    }

    // Get buyer wallet balance
    const buyerBalance = buyerWalletDoc.exists ? (buyerWalletDoc.data()!.balance || 0) : 0;

    console.log(`💰 [PLACE ORDER] Buyer balance: ₦${buyerBalance}, Order total: ₦${data.totalAmount}`);

    // Check sufficient balance
    if (buyerBalance < data.totalAmount) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Insufficient wallet balance. You have ₦${buyerBalance.toFixed(2)}, but need ₦${data.totalAmount.toFixed(2)}`
      );
    }

    // ============================================================================
    // 5. CREATE ORDER IN TRANSACTION
    // ============================================================================
    console.log(`💳 [PLACE ORDER] Creating order and processing payment`);

    const orderId = db.collection('orders').doc().id;
    const orderRef = db.collection('orders').doc(orderId);
    const buyerWalletRef = db.collection('wallet_balances').doc(userId);

    try {
      await db.runTransaction(async (transaction) => {
        // Re-check wallet balance in transaction
        const freshBuyerWallet = await transaction.get(buyerWalletRef);
        const currentBalance = freshBuyerWallet.exists ? (freshBuyerWallet.data()!.balance || 0) : 0;

        if (currentBalance < data.totalAmount) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'Insufficient balance. Please try again.'
          );
        }

        // Re-check product stock in transaction
        const freshProduct = await transaction.get(productDoc.ref);
        const currentStock = freshProduct.data()!.stock_quantity;

        if (currentStock < data.quantity) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            `Only ${currentStock} items left in stock`
          );
        }

        // Calculate amounts
        const subtotal = data.unitPrice * data.quantity;
        const merchantAmount = data.totalAmount - data.deliveryFee; // Merchant gets total minus delivery fee

        // Create buyer wallet transaction record (payment deducted)
        const buyerTxRef = db.collection('wallet_transactions').doc();
        const buyerTxTime = admin.firestore.Timestamp.now();
        transaction.set(buyerTxRef, {
          user_id: userId,
          type: 'debit',
          amount: data.totalAmount,
          balance_before: currentBalance,
          balance_after: currentBalance - data.totalAmount,
          description: `Order payment for ${product.name} (held in escrow)`,
          reference: orderId,
          metadata: {
            order_id: orderId,
            product_id: data.productId,
            merchant_id: data.merchantId,
            status: 'escrow', // Payment is in escrow until delivery
          },
          created_at: buyerTxTime,
        });

        // Create order document with escrow info
        const now = admin.firestore.Timestamp.now();
        const fiveHoursLater = admin.firestore.Timestamp.fromMillis(now.toMillis() + (5 * 60 * 60 * 1000)); // 5 hours
        
        const orderData: any = {
          user_id: userId,
          merchant_id: data.merchantId,
          product_id: data.productId,
          product_name: product.name,
          product_image: product.images?.[0] || null,
          quantity: data.quantity,
          unit_price: data.unitPrice,
          subtotal: subtotal,
          delivery_fee: data.deliveryFee,
          discount_amount: data.discountAmount || 0,
          coupon_id: data.couponId || null,
          total_amount: data.totalAmount,
          merchant_amount: merchantAmount, // Amount merchant will receive on completion
          status: 'paid', // Order is paid, waiting for merchant to accept
          payment_status: 'paid',
          payment_method: 'wallet',
          customer_notes: data.customerNotes || '',
          shipping_address_id: data.shippingAddressId || null,
          created_at: FieldValue.serverTimestamp(),
          updated_at: FieldValue.serverTimestamp(),
          // Estimated delivery (3-5 business days from now)
          estimated_delivery_date: admin.firestore.Timestamp.fromDate(
            new Date(Date.now() + 5 * 24 * 60 * 60 * 1000)
          ),
          // Timeout & Deadline fields for automated processing
          merchant_response_deadline: fiveHoursLater, // Merchant has 5 hours to accept/reject
          // Escrow data - payment is held until order is completed
          escrow_amount: merchantAmount,
          escrow_status: 'held', // Will be released when order is completed
          buyer_wallet_tx_id: buyerTxRef.id,
        };

        transaction.set(orderRef, orderData);

        // Deduct from buyer wallet (payment goes into escrow)
        transaction.set(buyerWalletRef, {
          balance: currentBalance - data.totalAmount,
          updated_at: FieldValue.serverTimestamp(),
        }, { merge: true });

        // Note: Merchant wallet will be credited when order status changes to 'completed'
        // This happens in the order status update Cloud Function

        // Update product stock
        transaction.update(productDoc.ref, {
          stock_quantity: currentStock - data.quantity,
          updated_at: FieldValue.serverTimestamp(),
        });

        // Update coupon usage if applicable
        if (data.couponId) {
          const couponRef = db.collection('coupons').doc(data.couponId);
          transaction.update(couponRef, {
            times_used: FieldValue.increment(1),
            updated_at: FieldValue.serverTimestamp(),
          });
        }

        console.log(`✅ [PLACE ORDER] Order ${orderId} created successfully`);
      });

      // ============================================================================
      // 6. RETURN SUCCESS RESPONSE
      // ============================================================================
      return {
        success: true,
        orderId: orderId,
        message: 'Order placed successfully',
        newBalance: buyerBalance - data.totalAmount,
      };

    } catch (error: any) {
      console.error('❌ [PLACE ORDER] Transaction error:', error);
      
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      
      throw new functions.https.HttpsError(
        'internal',
        `Failed to place order: ${error.message || 'Unknown error'}`
      );
    }
  });

