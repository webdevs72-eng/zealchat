// Admin Cloud Function: Get Dashboard Statistics
// Get overview statistics for admin dashboard

import * as admin from 'firebase-admin';
import { CallableContext, HttpsError } from '../types/callable.types';

// Cache configuration
const CACHE_DURATION_MS = 5 * 60 * 1000; // 5 minutes
let cachedStats: any = null;
let cacheTimestamp = 0;

export const getDashboardStats = async (
  data: any,
  context: CallableContext
) => {
  // Check cache first
  const now = Date.now();
  if (cachedStats && (now - cacheTimestamp) < CACHE_DURATION_MS) {
    console.log('📦 Returning cached dashboard stats (age:', Math.floor((now - cacheTimestamp) / 1000), 'seconds)');
    return cachedStats;
  }
  
  console.log('🔄 Cache miss or expired, fetching fresh dashboard stats...');
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated to view dashboard.'
    );
  }

  const userId = context.auth.uid;

  try {
    // Debug logging
    console.log('🔍 Checking admin status for user:', userId);
    
    // Check if user is admin
    const adminDoc = await admin
      .firestore()
      .collection('admins')
      .doc(userId)
      .get();

    console.log('📊 Admin document exists:', adminDoc.exists);
    if (adminDoc.exists) {
      console.log('✅ Admin data:', adminDoc.data());
    } else {
      console.log('❌ No admin document found in /admins/' + userId);
    }

    if (!adminDoc.exists) {
      throw new HttpsError(
        'permission-denied',
        'User does not have admin privileges.'
      );
    }

      // Get today's date range
      const now = new Date();
      const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
      const todayEnd = new Date(todayStart);
      todayEnd.setDate(todayEnd.getDate() + 1);

      // Get today's bill payment transactions
      const todayBillPaymentsSnapshot = await admin
        .firestore()
        .collection('bill_payment_transactions')
        .where('created_at', '>=', admin.firestore.Timestamp.fromDate(todayStart))
        .where('created_at', '<', admin.firestore.Timestamp.fromDate(todayEnd))
        .get();

      // Get today's wallet transactions
      const todayWalletSnapshot = await admin
        .firestore()
        .collection('wallet_transactions')
        .where('created_at', '>=', admin.firestore.Timestamp.fromDate(todayStart))
        .where('created_at', '<', admin.firestore.Timestamp.fromDate(todayEnd))
        .get();

      // Get today's checkout transactions
      const todayCheckoutSnapshot = await admin
        .firestore()
        .collection('checkout_transactions')
        .where('created_at', '>=', admin.firestore.Timestamp.fromDate(todayStart))
        .where('created_at', '<', admin.firestore.Timestamp.fromDate(todayEnd))
        .get();

      let todayTransactions = 0;
      let todayRevenue = 0;
      let todayProfit = 0;
      let todayDeposits = 0;
      let todayDepositAmount = 0;
      let todayWithdrawals = 0;
      let todayWithdrawalAmount = 0;
      const transactionsByCategory: Record<string, number> = {
        airtime: 0,
        data: 0,
        cable: 0,
        electricity: 0,
        wallet_credit: 0,
        wallet_debit: 0,
        bank_transfer: 0,
        checkout: 0,
      };
      const categoryBreakdown: Record<string, any> = {
        airtime: { count: 0, revenue: 0, profit: 0 },
        data: { count: 0, revenue: 0, profit: 0 },
        cable_tv: { count: 0, revenue: 0, profit: 0 },
        electricity: { count: 0, revenue: 0, profit: 0 },
      };

      // Process bill payment transactions
      todayBillPaymentsSnapshot.forEach((doc) => {
        const txn = doc.data();
        if (txn.status === 'completed') {
          todayTransactions++;
          todayRevenue += txn.amount || 0;
          todayProfit += txn.profit_earned || 0;

          const category = txn.category as string;
          if (transactionsByCategory[category] !== undefined) {
            transactionsByCategory[category]++;
          }
          
          // Update category breakdown
          if (category === 'airtime') {
            categoryBreakdown.airtime.count++;
            categoryBreakdown.airtime.revenue += txn.amount || 0;
            categoryBreakdown.airtime.profit += txn.profit_earned || 0;
          } else if (category === 'data') {
            categoryBreakdown.data.count++;
            categoryBreakdown.data.revenue += txn.amount || 0;
            categoryBreakdown.data.profit += txn.profit_earned || 0;
          } else if (category === 'cable') {
            categoryBreakdown.cable_tv.count++;
            categoryBreakdown.cable_tv.revenue += txn.amount || 0;
            categoryBreakdown.cable_tv.profit += txn.profit_earned || 0;
          } else if (category === 'electricity') {
            categoryBreakdown.electricity.count++;
            categoryBreakdown.electricity.revenue += txn.amount || 0;
            categoryBreakdown.electricity.profit += txn.profit_earned || 0;
          }
        }
      });

      // Process wallet transactions
      todayWalletSnapshot.forEach((doc) => {
        const txn = doc.data();
        todayTransactions++;
        
        const type = txn.type as string;
        const category = txn.category as string;
        const source = txn.source as string;
        const metadata = txn.metadata || {};
        
        if (type === 'credit') {
          transactionsByCategory.wallet_credit++;
          
          // Check if this is a deposit (virtual account or checkout)
          if (source === 'virtual_account' || source === 'checkout') {
            todayDeposits++;
            todayDepositAmount += txn.amount || 0;
            
            // Add admin deposit fee to profit
            const adminDepositFee = metadata.admin_deposit_fee || 0;
            todayProfit += adminDepositFee;
          }
          // Do NOT count refunds or other credits as revenue - they reduce our profit
        } else if (type === 'debit') {
          transactionsByCategory.wallet_debit++;
          
          // Track bank transfers separately
          if (category === 'bank_transfer') {
            transactionsByCategory.bank_transfer++;
            todayWithdrawals++;
            todayWithdrawalAmount += txn.transfer_amount || txn.amount || 0;
            
            // Add admin fee to profit
            const adminFee = txn.admin_fee || 0;
            todayProfit += adminFee;
          }
        }
      });

      // Process checkout transactions (deposits)
      todayCheckoutSnapshot.forEach((doc) => {
        const txn = doc.data();
        if (txn.status === 'success') {
          todayTransactions++;
          todayDeposits++;
          todayDepositAmount += txn.amount || 0;
          transactionsByCategory.checkout++;
          
          // Calculate actual profit: admin fee - StroWallet fee
          const adminFee = txn.admin_deposit_fee || txn.deposit_fee || 0;
          const strowalletFee = txn.strowallet_fee || 0;
          const actualProfit = Math.max(0, adminFee - strowalletFee);
          
          todayProfit += actualProfit;
        }
      });

      // Get overall statistics (all time)
      const allBillPaymentsSnapshot = await admin
        .firestore()
        .collection('bill_payment_transactions')
        .where('status', '==', 'completed')
        .get();

      const allCheckoutSnapshot = await admin
        .firestore()
        .collection('checkout_transactions')
        .where('status', '==', 'success')
        .get();

      const allWalletSnapshot = await admin
        .firestore()
        .collection('wallet_transactions')
        .get();

      let totalTransactions = 0;
      let totalRevenue = 0;
      let totalProfit = 0;
      let totalDeposits = 0;
      let totalDepositAmount = 0;
      let totalWithdrawals = 0;
      let totalWithdrawalAmount = 0;

      // Count bill payments
      allBillPaymentsSnapshot.forEach((doc) => {
        const txn = doc.data();
        totalTransactions++;
        totalRevenue += txn.amount || 0;
        totalProfit += txn.profit_earned || 0;
      });

      // Count checkout transactions (deposits)
      allCheckoutSnapshot.forEach((doc) => {
        const txn = doc.data();
        totalTransactions++; // Count as transaction
        totalDeposits++;
        totalDepositAmount += txn.amount || 0;
        
        // Calculate actual profit: admin fee - StroWallet fee
        const adminFee = txn.admin_deposit_fee || txn.deposit_fee || 0;
        const strowalletFee = txn.strowallet_fee || 0;
        const actualProfit = Math.max(0, adminFee - strowalletFee);
        
        totalProfit += actualProfit;
      });

      // Count wallet transactions
      allWalletSnapshot.forEach((doc) => {
        const txn = doc.data();
        totalTransactions++; // Count as transaction
        
        const type = txn.type as string;
        const category = txn.category as string;
        const source = txn.source as string;
        const metadata = txn.metadata || {};
        
        if (type === 'credit') {
          // Check if this is a deposit (virtual account or checkout)
          if (source === 'virtual_account' || source === 'checkout') {
            totalDeposits++;
            totalDepositAmount += txn.amount || 0;
            
            // Add admin deposit fee to profit
            const adminDepositFee = metadata.admin_deposit_fee || 0;
            totalProfit += adminDepositFee;
          }
          // Do NOT count refunds or other credits as revenue
        } else if (type === 'debit' && category === 'bank_transfer') {
          totalWithdrawals++;
          totalWithdrawalAmount += txn.transfer_amount || txn.amount || 0;
          
          // Add admin fee to profit
          const adminFee = txn.admin_fee || 0;
          totalProfit += adminFee;
        }
      });

      // Get user statistics
      const usersSnapshot = await admin.firestore().collection('users').get();
      const totalUsers = usersSnapshot.size;

      // Get active users (users with transactions in last 30 days)
      const thirtyDaysAgo = new Date();
      thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

      const activeUserIds = new Set<string>();
      
      // Check bill payment transactions
      const activeBillPaymentsSnapshot = await admin
        .firestore()
        .collection('bill_payment_transactions')
        .where(
          'created_at',
          '>=',
          admin.firestore.Timestamp.fromDate(thirtyDaysAgo)
        )
        .get();
      
      activeBillPaymentsSnapshot.forEach((doc) => {
        activeUserIds.add(doc.data().user_id);
      });

      // Check wallet transactions
      const activeWalletSnapshot = await admin
        .firestore()
        .collection('wallet_transactions')
        .where(
          'created_at',
          '>=',
          admin.firestore.Timestamp.fromDate(thirtyDaysAgo)
        )
        .get();
      
      activeWalletSnapshot.forEach((doc) => {
        activeUserIds.add(doc.data().user_id);
      });

      // Check checkout transactions
      const activeCheckoutSnapshot = await admin
        .firestore()
        .collection('checkout_transactions')
        .where(
          'created_at',
          '>=',
          admin.firestore.Timestamp.fromDate(thirtyDaysAgo)
        )
        .get();
      
      activeCheckoutSnapshot.forEach((doc) => {
        activeUserIds.add(doc.data().user_id);
      });

      const activeUsers = activeUserIds.size;

      // Get total of all user wallet balances
      let totalWalletBalance = 0;
      try {
        console.log('💰 Calculating total wallet balance...');
        const walletsSnapshot = await admin.firestore().collection('wallet_balances').get();
        console.log(`   Processing ${walletsSnapshot.size} wallet_balances documents`);
        
        walletsSnapshot.forEach((doc) => {
          const wallet = doc.data();
          const balance = wallet.balance || 0;
          console.log(`   User ${doc.id}: ₦${balance}`);
          totalWalletBalance += balance;
        });
        
        console.log(`   ✅ Total wallet balance across all users: ₦${totalWalletBalance}`);
      } catch (error) {
        console.error('❌ Error calculating wallet balance:', error);
        // Continue execution even if wallet calculation fails
        totalWalletBalance = 0;
      }

      // Get StroWallet balance
      const healthDoc = await admin
        .firestore()
        .collection('system_health')
        .doc('strowallet')
        .get();

      const stroWalletBalance = healthDoc.exists
        ? healthDoc.data()?.balance || 0
        : 0;

      // Get VTU Naija balance
      const vtuHealthDoc = await admin
        .firestore()
        .collection('system_health')
        .doc('vtu_naija')
        .get();

      const vtuNaijaBalance = vtuHealthDoc.exists
        ? vtuHealthDoc.data()?.balance || 0
        : 0;

      const vtuNaijaStatus = vtuHealthDoc.exists
        ? vtuHealthDoc.data()?.status || 'unknown'
        : 'unknown';

      const vtuLastChecked = vtuHealthDoc.exists
        ? vtuHealthDoc.data()?.last_checked
        : null;

      // Log VTU balance data for debugging
      console.log('📊 VTU Naija Balance Data:');
      console.log('   Document exists:', vtuHealthDoc.exists);
      console.log('   Balance:', vtuNaijaBalance);
      console.log('   Status:', vtuNaijaStatus);
      console.log('   Last checked:', vtuLastChecked);

      // Get recent transactions (last 10) from all sources
      const recentBillPayments = await admin
        .firestore()
        .collection('bill_payment_transactions')
        .orderBy('created_at', 'desc')
        .limit(5)
        .get();

      const recentCheckout = await admin
        .firestore()
        .collection('checkout_transactions')
        .orderBy('created_at', 'desc')
        .limit(5)
        .get();

      const recentWallet = await admin
        .firestore()
        .collection('wallet_transactions')
        .orderBy('created_at', 'desc')
        .limit(5)
        .get();

      const recentTransactions: any[] = [];
      
      // Add bill payments
      recentBillPayments.forEach((doc) => {
        const txn = doc.data();
        recentTransactions.push({
          id: doc.id,
          category: txn.category,
          amount: txn.amount,
          status: txn.status,
          timestamp: txn.created_at.toDate().toISOString(),
          user_id: txn.user_id,
        });
      });

      // Add checkout transactions
      recentCheckout.forEach((doc) => {
        const txn = doc.data();
        recentTransactions.push({
          id: doc.id,
          category: 'checkout_payment',
          amount: txn.amount,
          status: txn.status,
          timestamp: txn.created_at.toDate().toISOString(),
          user_id: txn.user_id,
        });
      });

      // Add wallet transactions
      recentWallet.forEach((doc) => {
        const txn = doc.data();
        recentTransactions.push({
          id: doc.id,
          category: txn.type === 'credit' ? 'wallet_credit' : 'wallet_debit',
          amount: txn.amount,
          status: txn.status || 'completed',
          timestamp: txn.created_at.toDate().toISOString(),
          user_id: txn.user_id,
        });
      });

      // Sort by timestamp and take top 3
      recentTransactions.sort((a, b) => 
        new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime()
      );
      const top3Recent = recentTransactions.slice(0, 3);

      const result = {
        success: true,
        stats: {
          today_transactions: todayTransactions,
          today_revenue: todayRevenue,
          today_profit: todayProfit,
          today_deposits: todayDeposits,
          today_deposit_amount: todayDepositAmount,
          today_withdrawals: todayWithdrawals,
          today_withdrawal_amount: todayWithdrawalAmount,
          active_users: activeUsers,
          total_users: totalUsers,
          total_transactions: totalTransactions,
          total_revenue: totalRevenue,
          total_profit: totalProfit,
          total_deposits: totalDeposits,
          total_deposit_amount: totalDepositAmount,
          total_withdrawals: totalWithdrawals,
          total_withdrawal_amount: totalWithdrawalAmount,
          total_wallet_balance: totalWalletBalance,
          strowallet_balance: stroWalletBalance,
          vtu_naija_balance: vtuNaijaBalance,
          vtu_naija_status: vtuNaijaStatus,
          vtu_naija_last_checked: vtuLastChecked?.toDate().toISOString() || null,
          category_breakdown: categoryBreakdown,
          transactions_by_category: transactionsByCategory,
      recent_transactions: top3Recent,
    },
  };
  
      // Cache the result
      cachedStats = result;
      cacheTimestamp = Date.now();
      console.log('💾 Dashboard stats cached for 5 minutes');
      
      return result;
} catch (error: any) {
  console.error('Error fetching dashboard stats:', error);

  if (error instanceof HttpsError) {
    throw error;
  }

  throw new HttpsError(
    'internal',
    'Failed to fetch dashboard statistics',
    error.message
  );
}
};
