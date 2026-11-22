/**
 * Upgrade Payscribe Customer to Tier-1
 * 
 * Callable function to upgrade customer with KYC information
 * Enables virtual account access
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { upgradeToTier1, getCustomerDetails } from '../helpers/payscribeClient';
import { notifyAdmins } from '../helpers/adminNotificationHelper';
import { getPayscribeSDK, handleSDKError } from '../helpers/payscribeSDK';

interface UpgradeToTier1Request {
  dob: string; // YYYY-MM-DD
  address: {
    street: string;
    city: string;
    state: string;
    country: string; // 'NG'
    postal_code: string;
  };
  identification_type: 'BVN' | 'NIN' | 'PASSPORT';
  identification_number: string;
  photo_url?: string; // Firebase Storage URL
}

interface UpgradeToTier1Response {
  success: boolean;
  tier: 'tier1';
  virtual_account?: {
    account_number: string;
    bank: string;
    account_name: string;
  };
  error?: string;
}

export const upgradePayscribeToTier1 = functions.https.onCall(
  async (data: UpgradeToTier1Request, context): Promise<UpgradeToTier1Response> => {
    try {
      // ========================================================================
      // STEP 1: Validate Authentication
      // ========================================================================
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }

      const userId = context.auth.uid;

      console.log(`⬆️ Upgrading user to Tier-1: ${userId}`);

      // ========================================================================
      // STEP 2: Validate Input
      // ========================================================================
      if (!data.dob || !data.address || !data.identification_type || !data.identification_number) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'DOB, address, identification type, and identification number are required'
        );
      }

      // Validate age (must be 18+)
      const dobDate = new Date(data.dob);
      const age = Math.floor((Date.now() - dobDate.getTime()) / (365.25 * 24 * 60 * 60 * 1000));
      if (age < 18) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'User must be at least 18 years old'
        );
      }

      // ========================================================================
      // STEP 3: Get Customer ID
      // ========================================================================
      const db = admin.firestore();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists || !userDoc.data()?.payscribe_customer_id) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Customer must be created first (Tier-0)'
        );
      }

      const customerId = userDoc.data()!.payscribe_customer_id;
      const currentTier = userDoc.data()!.payscribe_tier;

      // Check if already tier-1
      if (currentTier === 'tier1' || currentTier === 'tier2') {
        console.log(`✅ Customer already tier-1 or higher`);
        
        // Fetch current customer details to get virtual account
        const customerDetails = await getCustomerDetails(customerId);
        let virtualAccount = customerDetails.accounts.find(acc => acc.status === 'active');

        // If no virtual account exists, create one using SDK
        if (!virtualAccount || customerDetails.accounts.length === 0) {
          console.log('🏦 No virtual account found - creating via Payscribe SDK...');
          
          try {
            // Initialize Payscribe SDK
            const payscribe = await getPayscribeSDK();

            // Create static virtual account with BVN
            console.log(`📞 Creating virtual account for customer: ${customerId}`);
            console.log(`🆔 BVN: ${data.identification_number}`);
            
            const accountResult = await payscribe.virtualAccounts.createStatic({
              customerId: customerId,
              banks: ['palmpay'], // Using Palmpay as default
              currency: 'NGN',
              identity: {
                type: 'bvn',
                number: data.identification_number,
              },
            });

            console.log(`✅ Virtual account created successfully`);
            console.log(`Account: ${JSON.stringify(accountResult)}`);

            // Refresh customer details to get the new account
            await new Promise(resolve => setTimeout(resolve, 2000)); // Wait 2s
            const refreshedDetails = await getCustomerDetails(customerId);
            virtualAccount = refreshedDetails.accounts.find(acc => acc.status === 'active');

            if (!virtualAccount) {
              console.warn('⚠️ Virtual account created but not found in customer details yet');
              return {
                success: true,
                tier: 'tier1',
                virtual_account: undefined,
                error: 'Virtual account is being created. Please check back in a moment.',
              };
            }
          } catch (sdkError: any) {
            handleSDKError(sdkError, 'virtual account creation');
          }
        }

        // Virtual account found, save to Firestore
        console.log(`🏦 Virtual account found: ${virtualAccount.account}`);
        
        await db.collection('users').doc(userId).update({
          payscribe_virtual_account: virtualAccount.account,
          payscribe_virtual_account_bank: virtualAccount.bank,
          payscribe_virtual_account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        console.log(`✅ Virtual account saved to Firestore for user: ${userId}`);

        return {
          success: true,
          tier: 'tier1',
          virtual_account: {
            account_number: virtualAccount.account,
            bank: virtualAccount.bank,
            account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
          },
        };
      }

      // ========================================================================
      // STEP 4: Upgrade to Tier-1 via Payscribe API
      // ========================================================================
      console.log('🌐 Calling Payscribe Upgrade to Tier-1 API...');
      console.log(`Customer ID: ${customerId}`);
      console.log(`DOB: ${data.dob}`);
      console.log(`ID Type: ${data.identification_type}`);

      await upgradeToTier1(
        customerId,
        data.dob,
        data.address,
        data.identification_type,
        data.identification_number,
        data.photo_url
      );

      console.log(`✅ Customer upgraded to Tier-1`);

      // ========================================================================
      // STEP 5: Wait briefly for Payscribe to create virtual account
      // ========================================================================
      console.log('⏳ Waiting for Payscribe to create virtual account...');
      await new Promise(resolve => setTimeout(resolve, 2000)); // Wait 2 seconds

      // ========================================================================
      // STEP 6: Fetch Customer Details (includes auto-created virtual account)
      // ========================================================================
      console.log('🔍 Fetching customer details with virtual account...');

      const customerDetails = await getCustomerDetails(customerId);
      
      // Find active virtual account
      let virtualAccount = customerDetails.accounts.find(acc => acc.status === 'active');

      if (!virtualAccount) {
        console.warn('⚠️ No virtual account found - creating via Payscribe SDK...');
        
        try {
          // Initialize Payscribe SDK
          const payscribe = await getPayscribeSDK();

          // Create static virtual account with BVN
          console.log(`📞 Creating virtual account for customer: ${customerId}`);
          
          const accountResult = await payscribe.virtualAccounts.createStatic({
            customerId: customerId,
            banks: ['palmpay'],
            currency: 'NGN',
            identity: {
              type: 'bvn',
              number: data.identification_number,
            },
          });

          console.log(`✅ Virtual account created: ${JSON.stringify(accountResult)}`);

          // Refresh customer details
          await new Promise(resolve => setTimeout(resolve, 2000));
          const refreshedDetails = await getCustomerDetails(customerId);
          virtualAccount = refreshedDetails.accounts.find(acc => acc.status === 'active');

          if (virtualAccount) {
            console.log(`✅ Virtual Account Confirmed: ${virtualAccount.account} (${virtualAccount.bank})`);
          }
        } catch (sdkError: any) {
          handleSDKError(sdkError, 'virtual account creation (new tier 1)');
        }
      } else {
        console.log(`✅ Virtual Account Found: ${virtualAccount.account} (${virtualAccount.bank})`);
      }

      // ========================================================================
      // STEP 7: Update User Document in Firestore
      // ========================================================================
      const updateData: any = {
        payscribe_tier: 'tier1',
        dob: data.dob,
        address: data.address,
        bvn_verified: data.identification_type === 'BVN',
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      };

      if (data.photo_url) {
        updateData.photo_url = data.photo_url;
      }

      if (virtualAccount) {
        updateData.payscribe_virtual_account = virtualAccount.account;
        updateData.payscribe_virtual_account_bank = virtualAccount.bank;
        updateData.payscribe_virtual_account_name = 
          `${customerDetails.first_name} ${customerDetails.last_name}`;
      }

      await db.collection('users').doc(userId).update(updateData);

      console.log(`💾 Updated user document with tier-1 data`);

      // ========================================================================
      // STEP 8: Notify Admins
      // ========================================================================
      try {
        const userName = `${userDoc.data()!.firstName || ''} ${userDoc.data()!.lastName || ''}`.trim();
        const userEmail = userDoc.data()!.email || 'Unknown';

        await notifyAdmins(
          'tier_upgrade_notifications_enabled',
          '🎉 User Upgraded to Tier 1',
          `${userName || userEmail} has completed Tier 1 KYC verification`,
          {
            user_id: userId,
            user_name: userName,
            user_email: userEmail,
            tier: 'tier1',
            timestamp: new Date().toISOString(),
          }
        );

        console.log('✅ Admin notifications sent');
      } catch (notificationError) {
        console.warn('⚠️ Failed to send admin notifications:', notificationError);
        // Don't fail the upgrade if notifications fail
      }

      return {
        success: true,
        tier: 'tier1',
        virtual_account: virtualAccount ? {
          account_number: virtualAccount.account,
          bank: virtualAccount.bank,
          account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
        } : undefined,
      };
    } catch (error: any) {
      console.error('❌ Error upgrading to Tier-1:', error);

      // Check if it's a Payscribe validation error (e.g., invalid BVN)
      if (error.message.includes('BVN') || error.message.includes('verification')) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          `KYC verification failed: ${error.message}`
        );
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to upgrade to Tier-1'
      );
    }
  }
);
