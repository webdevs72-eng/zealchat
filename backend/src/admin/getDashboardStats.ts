// Admin Cloud Function: Get Dashboard Statistics (OPTIMIZED)
// Separates real-time, slow-changing, and static data with appropriate caching

import * as admin from 'firebase-admin';
import { CallableContext, HttpsError } from '../types/callable.types';

// Cache configuration - different TTLs for different data types
const REALTIME_CACHE_MS = 30 * 1000; // 30 seconds - today's stats, recent transactions
const SLOWCHANGE_CACHE_MS = 60 * 60 * 1000; // 1 hour - total users, all-time stats
const STATIC_CACHE_MS = 24 * 60 * 60 * 1000; // 24 hours - provider balances

interface CacheEntry<T> {
  data: T;
  timestamp: number;
}

// Separate caches for different data types
let realtimeCache: CacheEntry<any> | null = null;
let slowChangeCache: CacheEntry<any> | null = null;
let staticCache: CacheEntry<any> | null = null;

/**
 * Check if cache is still valid
 */
function isCacheValid(cache: CacheEntry<any> | null, maxAge: number): boolean {
  if (!cache) return false;
  return (Date.now() - cache.timestamp) < maxAge;
}

/**
 * Fetch real-time data (today's transactions, recent activity)
 * Cached for 30 seconds
 */
async function fetchRealtimeData() {
  if (isCacheValid(realtimeCache, REALTIME_CACHE_MS)) {
    console.log('📦 Returning cached real-time data');
    return realtimeCache!.data;
  }

  console.log('🔄 Fetching fresh real-time data...');

  const now = new Date();
  const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const todayEnd = new Date(todayStart);
  todayEnd.setDate(todayEnd.getDate() + 1);

  // TODAY'S TRANSACTIONS ONLY (limited scope)
  const [todayBillPayments, todayWallet, todayCheckout, recentTransactions] = await Promise.all([
    admin
      .firestore()
      .collection('bill_payment_transactions')
      .where('created_at', '>=', admin.firestore.Timestamp.fromDate(todayStart))
      .where('created_at', '<', admin.firestore.Timestamp.fromDate(todayEnd))
      .get(),
    
    admin
      .firestore()
      .collection('wallet_transactions')
      .where('created_at', '>=', admin.firestore.Timestamp.fromDate(todayStart))
      .where('created_at', '<', admin.firestore.Timestamp.fromDate(todayEnd))
      .get(),
    
    admin
      .firestore()
      .collection('checkout_transactions')
      .where('created_at', '>=', admin.firestore.Timestamp.fromDate(todayStart))
      .where('created_at', '<', admin.firestore.Timestamp.fromDate(todayEnd))
      .get(),
    
    // Recent 10 transactions across all types
    admin
      .firestore()
      .collection('bill_payment_transactions')
      .orderBy('created_at', 'desc')
      .limit(10)
      .get(),
  ]);

  let todayStats = {
    transactions: 0,
    revenue: 0,
    profit: 0,
    deposits: 0,
    depositAmount: 0,
    withdrawals: 0,
    withdrawalAmount: 0,
  };

  const categoryBreakdown: Record<string, any> = {
    airtime: { count: 0, revenue: 0, profit: 0 },
    data: { count: 0, revenue: 0, profit: 0 },
    cable_tv: { count: 0, revenue: 0, profit: 0 },
    electricity: { count: 0, revenue: 0, profit: 0 },
  };

  // Process today's bill payments
  todayBillPayments.forEach((doc) => {
    const txn = doc.data();
    if (txn.status === 'completed') {
      todayStats.transactions++;
      todayStats.revenue += txn.amount || 0;
      todayStats.profit += txn.profit_earned || 0;

      const category = txn.category as string;
      if (categoryBreakdown[category]) {
        categoryBreakdown[category].count++;
        categoryBreakdown[category].revenue += txn.amount || 0;
        categoryBreakdown[category].profit += txn.profit_earned || 0;
      }
    }
  });

  // Process today's wallet transactions
  todayWallet.forEach((doc) => {
    const txn = doc.data();
    todayStats.transactions++;
    
    const type = txn.type as string;
    const category = txn.category as string;
    const source = txn.source as string;
    const metadata = txn.metadata || {};
    
    if (type === 'credit' && (source === 'virtual_account' || source === 'checkout')) {
      todayStats.deposits++;
      todayStats.depositAmount += txn.amount || 0;
      todayStats.profit += metadata.admin_deposit_fee || 0;
    } else if (type === 'debit' && category === 'bank_transfer') {
      todayStats.withdrawals++;
      todayStats.withdrawalAmount += txn.transfer_amount || txn.amount || 0;
      todayStats.profit += txn.admin_fee || 0;
    }
  });

  // Process today's checkout
  todayCheckout.forEach((doc) => {
    const txn = doc.data();
    if (txn.status === 'success') {
      todayStats.transactions++;
      todayStats.deposits++;
      todayStats.depositAmount += txn.amount || 0;
      
      const adminFee = txn.admin_deposit_fee || txn.deposit_fee || 0;
      const strowalletFee = txn.strowallet_fee || 0;
      todayStats.profit += Math.max(0, adminFee - strowalletFee);
    }
  });

  // Format recent transactions
  const recentList: any[] = [];
  recentTransactions.forEach((doc) => {
    const txn = doc.data();
    recentList.push({
      id: doc.id,
      category: txn.category,
      amount: txn.amount,
      status: txn.status,
      timestamp: txn.created_at.toDate().toISOString(),
      user_id: txn.user_id,
    });
  });

  const data = {
    today: todayStats,
    categoryBreakdown,
    recentTransactions: recentList.slice(0, 3),
  };

  realtimeCache = { data, timestamp: Date.now() };
  console.log('💾 Real-time data cached for 30 seconds');
  
  return data;
}

/**
 * Fetch slow-changing data (total users, all-time transaction counts)
 * Cached for 1 hour - use aggregation instead of querying all docs
 */
async function fetchSlowChangeData() {
  if (isCacheValid(slowChangeCache, SLOWCHANGE_CACHE_MS)) {
    console.log('📦 Returning cached slow-change data');
    return slowChangeCache!.data;
  }

  console.log('🔄 Fetching fresh slow-change data...');

  // Use aggregation queries instead of fetching all documents
  const [usersSnapshot, activeUserSnapshot] = await Promise.all([
    admin.firestore().collection('users').count().get(),
    
    // Active users in last 30 days
    admin
      .firestore()
      .collection('bill_payment_transactions')
      .where(
        'created_at',
        '>=',
        admin.firestore.Timestamp.fromDate(new Date(Date.now() - 30 * 24 * 60 * 60 * 1000))
      )
      .select('user_id') // Only fetch user_id field
      .get(),
  ]);

  const totalUsers = usersSnapshot.data().count;
  
  // Count unique active users
  const activeUserIds = new Set<string>();
  activeUserSnapshot.forEach((doc) => {
    activeUserIds.add(doc.data().user_id);
  });
  const activeUsers = activeUserIds.size;

  // Get total wallet balance efficiently
  let totalWalletBalance = 0;
  try {
    const walletsSnapshot = await admin
      .firestore()
      .collection('wallet_balances')
      .select('balance') // Only fetch balance field
      .get();
    
    walletsSnapshot.forEach((doc) => {
      totalWalletBalance += doc.data().balance || 0;
    });
  } catch (error) {
    console.error('❌ Error calculating wallet balance:', error);
  }

  const data = {
    totalUsers,
    activeUsers,
    totalWalletBalance,
  };

  slowChangeCache = { data, timestamp: Date.now() };
  console.log('💾 Slow-change data cached for 1 hour');
  
  return data;
}

/**
 * Fetch static/rarely-changing data (provider balances)
 * Cached for 24 hours
 */
async function fetchStaticData() {
  if (isCacheValid(staticCache, STATIC_CACHE_MS)) {
    console.log('📦 Returning cached static data');
    return staticCache!.data;
  }

  console.log('🔄 Fetching fresh static data...');

  const [stroWalletHealth, vtuHealth] = await Promise.all([
    admin.firestore().collection('system_health').doc('strowallet').get(),
    admin.firestore().collection('system_health').doc('vtu_naija').get(),
  ]);

  const data = {
    strowalletBalance: stroWalletHealth.exists ? stroWalletHealth.data()?.balance || 0 : 0,
    vtuBalance: vtuHealth.exists ? vtuHealth.data()?.balance || 0 : 0,
    vtuStatus: vtuHealth.exists ? vtuHealth.data()?.status || 'unknown' : 'unknown',
    vtuLastChecked: vtuHealth.exists && vtuHealth.data()?.last_checked
      ? vtuHealth.data()!.last_checked.toDate().toISOString()
      : null,
  };

  staticCache = { data, timestamp: Date.now() };
  console.log('💾 Static data cached for 24 hours');
  
  return data;
}

/**
 * Main dashboard stats function
 * Combines cached data from different sources
 */
export const getDashboardStats = async (
  data: any,
  context: CallableContext
) => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated to view dashboard.'
    );
  }

  const userId = context.auth.uid;

  try {
    console.log('🔍 Checking admin status for user:', userId);
    
    // Check if user is admin
    const adminDoc = await admin
      .firestore()
      .collection('admins')
      .doc(userId)
      .get();

    if (!adminDoc.exists) {
      throw new HttpsError(
        'permission-denied',
        'User does not have admin privileges.'
      );
    }

    // Fetch data from different cache layers in parallel
    const [realtime, slowChange, staticData] = await Promise.all([
      fetchRealtimeData(),
      fetchSlowChangeData(),
      fetchStaticData(),
    ]);

    // Combine all data
    return {
      success: true,
      stats: {
        // Today's real-time data (30s cache)
        today_transactions: realtime.today.transactions,
        today_revenue: realtime.today.revenue,
        today_profit: realtime.today.profit,
        today_deposits: realtime.today.deposits,
        today_deposit_amount: realtime.today.depositAmount,
        today_withdrawals: realtime.today.withdrawals,
        today_withdrawal_amount: realtime.today.withdrawalAmount,
        category_breakdown: realtime.categoryBreakdown,
        recent_transactions: realtime.recentTransactions,
        
        // Slow-changing data (1h cache)
        total_users: slowChange.totalUsers,
        active_users: slowChange.activeUsers,
        total_wallet_balance: slowChange.totalWalletBalance,
        
        // Static data (24h cache)
        strowallet_balance: staticData.strowalletBalance,
        vtu_naija_balance: staticData.vtuBalance,
        vtu_naija_status: staticData.vtuStatus,
        vtu_naija_last_checked: staticData.vtuLastChecked,
        
        // Note: All-time totals removed to reduce reads
        // Can be added as separate on-demand endpoint if needed
      },
    };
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
