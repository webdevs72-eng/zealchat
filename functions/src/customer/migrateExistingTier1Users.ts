/**
 * Migration Function: Create Virtual Accounts for Existing Tier 1 Users
 * 
 * This function backfills virtual accounts for users who were upgraded to Tier 1
 * before the virtual account creation feature was added.
 * 
 * Run this manually via Firebase Console or CLI:
 * firebase functions:call migrateExistingTier1Users
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { getCustomerDetails, createVirtualAccount } from '../helpers/payscribeClient';

interface MigrationResult {
  total_tier1_users: number;
  users_with_accounts: number;
  users_without_accounts: number;
  accounts_created: number;
  errors: Array<{ user_id: string; error: string }>;
}

export const migrateExistingTier1Users = functions
  .runWith({
    timeoutSeconds: 540, // 9 minutes
    memory: '1GB',
  })
  .https.onCall(
    async (data, context): Promise<MigrationResult> => {
      // ========================================================================
      // STEP 1: Validate Authorization (Admin Only)
      // ========================================================================
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }

      const userId = context.auth.uid;

      // Check if user is admin
      const adminDoc = await admin.firestore().collection('admins').doc(userId).get();
      if (!adminDoc.exists) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Only admins can run migrations'
        );
      }

      console.log(`🔧 Starting Tier 1 virtual account migration by admin: ${userId}`);

      // ========================================================================
      // STEP 2: Find All Tier 1 Users Without Virtual Accounts
      // ========================================================================
      const db = admin.firestore();
      const usersSnapshot = await db
        .collection('users')
        .where('payscribe_tier', '==', 'tier1')
        .get();

      console.log(`📊 Found ${usersSnapshot.size} tier-1 users`);

      const result: MigrationResult = {
        total_tier1_users: usersSnapshot.size,
        users_with_accounts: 0,
        users_without_accounts: 0,
        accounts_created: 0,
        errors: [],
      };

      // ========================================================================
      // STEP 3: Process Each User
      // ========================================================================
      for (const userDoc of usersSnapshot.docs) {
        const userData = userDoc.data();
        const customerId = userData.payscribe_customer_id;

        // Skip if no customer ID
        if (!customerId) {
          console.warn(`⚠️ User ${userDoc.id} has no customer_id`);
          result.errors.push({
            user_id: userDoc.id,
            error: 'No payscribe_customer_id',
          });
          continue;
        }

        // Check if virtual account already exists in Firestore
        if (userData.payscribe_virtual_account) {
          console.log(`✓ User ${userDoc.id} already has virtual account: ${userData.payscribe_virtual_account}`);
          result.users_with_accounts++;
          continue;
        }

        result.users_without_accounts++;

        try {
          // Fetch customer details from Payscribe
          console.log(`🔍 Checking Payscribe for user ${userDoc.id} (${customerId})...`);
          const customerDetails = await getCustomerDetails(customerId);

          // Check if account exists in Payscribe but not in Firestore
          const existingAccount = customerDetails.accounts.find(acc => acc.status === 'active');

          if (existingAccount) {
            // Account exists in Payscribe, just update Firestore
            console.log(`📝 Found existing account in Payscribe: ${existingAccount.account}`);
            
            await db.collection('users').doc(userDoc.id).update({
              payscribe_virtual_account: existingAccount.account,
              payscribe_virtual_account_bank: existingAccount.bank,
              payscribe_virtual_account_name: 
                `${customerDetails.first_name} ${customerDetails.last_name}`,
              updated_at: admin.firestore.FieldValue.serverTimestamp(),
            });

            result.accounts_created++;
            console.log(`✅ Updated Firestore for user ${userDoc.id}`);
          } else {
            // No account exists, create one
            console.log(`🏦 Creating virtual account for user ${userDoc.id}...`);
            
            const accountData = await createVirtualAccount(customerId, ['9PSB'], 'NGN');
            
            await db.collection('users').doc(userDoc.id).update({
              payscribe_virtual_account: accountData.account_number,
              payscribe_virtual_account_bank: accountData.bank,
              payscribe_virtual_account_name: accountData.account_name,
              updated_at: admin.firestore.FieldValue.serverTimestamp(),
            });

            result.accounts_created++;
            console.log(`✅ Created virtual account for user ${userDoc.id}: ${accountData.account_number}`);
          }
        } catch (error: any) {
          console.error(`❌ Error processing user ${userDoc.id}:`, error);
          result.errors.push({
            user_id: userDoc.id,
            error: error.message || 'Unknown error',
          });
        }

        // Small delay to avoid rate limiting
        await new Promise(resolve => setTimeout(resolve, 500));
      }

      // ========================================================================
      // STEP 4: Return Results
      // ========================================================================
      console.log('🎉 Migration complete!');
      console.log(`📊 Results:`);
      console.log(`   Total Tier 1 users: ${result.total_tier1_users}`);
      console.log(`   Already had accounts: ${result.users_with_accounts}`);
      console.log(`   Missing accounts: ${result.users_without_accounts}`);
      console.log(`   Accounts created/updated: ${result.accounts_created}`);
      console.log(`   Errors: ${result.errors.length}`);

      return result;
    }
  );
