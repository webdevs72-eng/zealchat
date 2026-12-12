import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_models.dart';

class AdminRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============= DASHBOARD STATS =============

  Future<AdminStats> getAdminStats() async {
    try {
      // Count total users
      final usersQuery = await _firestore.collection('users').count().get();
      final totalUsers = usersQuery.count ?? 0;

      // Count approved merchants
      final approvedMerchantsQuery = await _firestore
          .collection('merchants')
          .where('approval_status', isEqualTo: 'approved')
          .count()
          .get();
      final approvedMerchants = approvedMerchantsQuery.count ?? 0;

      // Count total orders
      final ordersQuery = await _firestore.collection('orders').count().get();
      final totalOrders = ordersQuery.count ?? 0;

      // Count open disputes
      final openDisputesQuery = await _firestore
          .collection('disputes')
          .where('status', isNotEqualTo: 'resolved')
          .count()
          .get();
      final openDisputes = openDisputesQuery.count ?? 0;

      // Count pending withdrawals
      final pendingWithdrawalsQuery = await _firestore
          .collection('withdrawals')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();
      final pendingWithdrawals = pendingWithdrawalsQuery.count ?? 0;

      // Count pending merchants
      final pendingMerchantsQuery = await _firestore
          .collection('merchants')
          .where('approval_status', isEqualTo: 'pending')
          .count()
          .get();
      final pendingMerchants = pendingMerchantsQuery.count ?? 0;

      return AdminStats(
        totalUsers: totalUsers,
        approvedMerchants: approvedMerchants,
        totalOrders: totalOrders,
        openDisputes: openDisputes,
        pendingWithdrawals: pendingWithdrawals,
        pendingMerchants: pendingMerchants,
      );
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch admin stats: $e');
    }
  }

  // ============= MERCHANTS MANAGEMENT =============

  Future<List<AdminMerchant>> getMerchants({String? statusFilter}) async {
    try {
      Query query = _firestore.collection('merchants');

      if (statusFilter != null && statusFilter.isNotEmpty) {
        query = query.where('approval_status', isEqualTo: statusFilter);
      }

      query = query.orderBy('created_at', descending: true);

      final snapshot = await query.get();

      final merchants = await Future.wait(
        snapshot.docs.map((doc) async {
          final data = doc.data() as Map<String, dynamic>;
          final userId = data['user_id'] as String?;

          // Fetch merchant profile
          Map<String, dynamic>? profileData;
          if (userId != null) {
            try {
              final profileDoc = await _firestore
                  .collection('users')
                  .doc(userId)
                  .get();
              profileData = profileDoc.data();
            } catch (e) {
              // Logging disabled
            }
          }

          return AdminMerchant.fromJson({
            ...data,
            'id': doc.id,
            'profiles': profileData,
          });
        }),
      );

      return merchants;
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch merchants: $e');
    }
  }

  Stream<List<AdminMerchant>> streamMerchants({String? statusFilter}) {
    Query query = _firestore.collection('merchants');

    if (statusFilter != null && statusFilter.isNotEmpty) {
      query = query.where('approval_status', isEqualTo: statusFilter);
    }

    query = query.orderBy('created_at', descending: true);

    return query.snapshots().asyncMap((snapshot) async {
      final merchants = await Future.wait(
        snapshot.docs.map((doc) async {
          final data = doc.data() as Map<String, dynamic>;
          final userId = data['user_id'] as String?;

          // Fetch merchant profile
          Map<String, dynamic>? profileData;
          if (userId != null) {
            try {
              final profileDoc = await _firestore
                  .collection('users')
                  .doc(userId)
                  .get();
              profileData = profileDoc.data();
            } catch (e) {
              // Logging disabled
            }
          }

          return AdminMerchant.fromJson({
            ...data,
            'id': doc.id,
            'profiles': profileData,
          });
        }),
      );

      return merchants;
    });
  }

  Future<AdminMerchant> getMerchantById(String merchantId) async {
    try {
      final doc = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .get();
      if (!doc.exists) {
        throw Exception('Merchant not found');
      }
      final data = doc.data() as Map<String, dynamic>;
      final userId = data['user_id'] as String?;

      // Fetch merchant profile
      Map<String, dynamic>? profileData;
      if (userId != null) {
        try {
          final profileDoc = await _firestore
              .collection('users')
              .doc(userId)
              .get();
          profileData = profileDoc.data();
        } catch (e) {
          // Logging disabled
        }
      }

      return AdminMerchant.fromJson({
        ...data,
        'id': doc.id,
        'profiles': profileData,
      });
    } catch (e) {
      throw Exception('Failed to fetch merchant: $e');
    }
  }

  Future<void> approveMerchant(String merchantId, {String? notes}) async {
    try {
      await _firestore.collection('merchants').doc(merchantId).update({
        'approval_status': 'approved',
        'approved_at': FieldValue.serverTimestamp(),
        'approval_notes': notes,
        // Set default values for fields required by queries
        'rating': 0.0,
        'total_products': 0,
        'total_orders': 0,
        'response_rate': 0.0,
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to approve merchant: $e');
    }
  }

  Future<void> rejectMerchant(String merchantId, String reason) async {
    try {
      await _firestore.collection('merchants').doc(merchantId).update({
        'approval_status': 'rejected',
        'rejection_reason': reason,
        'rejected_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to reject merchant: $e');
    }
  }

  Future<void> suspendMerchant(String merchantId, String reason) async {
    try {
      await _firestore.collection('merchants').doc(merchantId).update({
        'is_suspended': true,
        'suspension_reason': reason,
        'suspended_at': FieldValue.serverTimestamp(),
      });

      // Also suspend the associated user account
      final merchant = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .get();
      final userId = merchant['user_id'];
      await _firestore.collection('users').doc(userId).update({
        'is_suspended': true,
      });

      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to suspend merchant: $e');
    }
  }

  Future<void> unsuspendMerchant(String merchantId) async {
    try {
      await _firestore.collection('merchants').doc(merchantId).update({
        'is_suspended': false,
        'suspension_reason': null,
        'suspended_at': null,
      });

      // Also unsuspend the associated user account
      final merchant = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .get();
      final userId = merchant['user_id'];
      await _firestore.collection('users').doc(userId).update({
        'is_suspended': false,
      });

      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to unsuspend merchant: $e');
    }
  }

  // ============= USERS MANAGEMENT =============

  Future<List<AdminUser>> getUsers() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .orderBy('created_at', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return AdminUser.fromJson(data, doc.id);
      }).toList();
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch users: $e');
    }
  }

  Future<void> suspendUser(String userId, String reason) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'is_suspended': true,
        'suspension_reason': reason,
        'suspended_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to suspend user: $e');
    }
  }

  Future<void> unsuspendUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'is_suspended': false,
        'suspension_reason': null,
        'suspended_at': null,
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to unsuspend user: $e');
    }
  }

  Future<void> verifyUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'is_verified': true,
        'verified_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to verify user: $e');
    }
  }

  // ============= ORDERS MANAGEMENT =============

  Future<List<AdminOrder>> getOrders({String? statusFilter}) async {
    try {
      Query query = _firestore.collection('orders');

      if (statusFilter != null && statusFilter.isNotEmpty) {
        query = query.where('status', isEqualTo: statusFilter);
      }

      query = query.orderBy('created_at', descending: true);

      final snapshot = await query.get();

      final orders = await Future.wait(
        snapshot.docs.map((doc) async {
          final data = doc.data() as Map<String, dynamic>;
          final buyerId = data['user_id'] as String?;
          final merchantId = data['merchant_id'] as String?;

          // Fetch buyer profile
          Map<String, dynamic>? buyerProfileData;
          if (buyerId != null) {
            try {
              final profileDoc = await _firestore
                  .collection('users') // Changed from 'profiles' to 'users'
                  .doc(buyerId)
                  .get();
              buyerProfileData = profileDoc.data();
            } catch (e) {
              // Logging disabled
            }
          }

          // Fetch merchant profile
          Map<String, dynamic>? merchantProfileData;
          if (merchantId != null) {
            try {
              final merchantDoc = await _firestore
                  .collection('merchants')
                  .doc(merchantId)
                  .get();
              merchantProfileData = merchantDoc.data();
            } catch (e) {
              // Logging disabled
            }
          }

          return AdminOrder.fromJson({
            ...data,
            'id': doc.id,
            'buyer_profile': buyerProfileData,
            'merchant_profile': merchantProfileData,
          });
        }),
      );

      return orders;
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch orders: $e');
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': newStatus,
        'updated_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to update order status: $e');
    }
  }

  Future<void> processRefund(
    String orderId,
    double amount,
    String reason,
  ) async {
    try {
      final orderDoc = await _firestore.collection('orders').doc(orderId).get();
      final userId = orderDoc['user_id'] as String;
      final merchantId = orderDoc['merchant_id'] as String;

      // Update order status
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'refunded',
        'refund_amount': amount,
        'refund_reason': reason,
        'refunded_at': FieldValue.serverTimestamp(),
      });

      // Create refund transaction record
      await _firestore.collection('refund_transactions').add({
        'order_id': orderId,
        'user_id': userId,
        'merchant_id': merchantId,
        'amount': amount,
        'reason': reason,
        'status': 'processed',
        'created_at': FieldValue.serverTimestamp(),
      });

      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to process refund: $e');
    }
  }

  // ============= DISPUTES MANAGEMENT =============

  Future<List<AdminDispute>> getDisputes({String? statusFilter}) async {
    try {
      Query query = _firestore.collection('disputes');

      if (statusFilter != null && statusFilter.isNotEmpty) {
        query = query.where('status', isNotEqualTo: 'resolved');
      }

      query = query.orderBy('created_at', descending: true);

      final snapshot = await query.get();

      final disputes = await Future.wait(
        snapshot.docs.map((doc) async {
          final data = doc.data() as Map<String, dynamic>;
          final orderId = data['order_id'] as String?;
          final openedBy = data['opened_by'] as String?;

          // Fetch order details
          Map<String, dynamic>? orderData;
          if (orderId != null) {
            try {
              final orderDoc = await _firestore
                  .collection('orders')
                  .doc(orderId)
                  .get();
              orderData = orderDoc.data();
            } catch (e) {
              // Logging disabled
            }
          }

          // Fetch profile of person who opened the dispute
          Map<String, dynamic>? profileData;
          if (openedBy != null) {
            try {
              final profileDoc = await _firestore
                  .collection('users') // Changed from 'profiles' to 'users'
                  .doc(openedBy)
                  .get();
              profileData = profileDoc.data();
            } catch (e) {
              // Logging disabled
            }
          }

          return AdminDispute.fromJson({
            ...data,
            'id': doc.id,
            'orders': orderData,
            'profiles': profileData,
          });
        }),
      );

      return disputes;
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch disputes: $e');
    }
  }

  Future<void> resolveDispute(
    String disputeId,
    String resolution, // 'buyer_favor', 'seller_favor', 'refund'
    String resolutionNotes,
  ) async {
    try {
      final disputeDoc = await _firestore
          .collection('disputes')
          .doc(disputeId)
          .get();
      final orderId = disputeDoc['order_id'] as String;

      await _firestore.collection('disputes').doc(disputeId).update({
        'status': 'resolved',
        'resolution': resolution,
        'resolution_notes': resolutionNotes,
        'resolved_at': FieldValue.serverTimestamp(),
      });

      // If refund is decided, process it
      if (resolution == 'refund' || resolution == 'buyer_favor') {
        final orderDoc = await _firestore
            .collection('orders')
            .doc(orderId)
            .get();
        final amount = orderDoc['total_amount'] as double;
        await processRefund(
          orderId,
          amount,
          'Dispute resolution: $resolutionNotes',
        );
      }

      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to resolve dispute: $e');
    }
  }

  // ============= WITHDRAWALS MANAGEMENT =============

  Future<List<AdminWithdrawal>> getWithdrawals({String? statusFilter}) async {
    try {
      Query query = _firestore.collection('withdrawals');

      if (statusFilter != null && statusFilter.isNotEmpty) {
        query = query.where('status', isEqualTo: statusFilter);
      }

      query = query.orderBy('created_at', descending: true);

      final snapshot = await query.get();

      final withdrawals = await Future.wait(
        snapshot.docs.map((doc) async {
          final data = doc.data() as Map<String, dynamic>;
          final merchantId = data['merchant_id'] as String?;

          // Fetch merchant profile
          Map<String, dynamic>? profileData;
          if (merchantId != null) {
            try {
              final merchantDoc = await _firestore
                  .collection('merchants')
                  .doc(merchantId)
                  .get();
              final userId = merchantDoc['user_id'] as String?;
              if (userId != null) {
                final profileDoc = await _firestore
                    .collection('users') // Changed from 'profiles' to 'users'
                    .doc(userId)
                    .get();
                profileData = profileDoc.data();
              }
            } catch (e) {
              // Logging disabled
            }
          }

          return AdminWithdrawal.fromJson({
            ...data,
            'id': doc.id,
            'profiles': profileData,
          });
        }),
      );

      return withdrawals;
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch withdrawals: $e');
    }
  }

  Future<void> approveWithdrawal(
    String withdrawalId,
    String bankTransactionId,
  ) async {
    try {
      await _firestore.collection('withdrawals').doc(withdrawalId).update({
        'status': 'approved',
        'approved_at': FieldValue.serverTimestamp(),
        'bank_transaction_id': bankTransactionId,
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to approve withdrawal: $e');
    }
  }

  Future<void> rejectWithdrawal(String withdrawalId, String reason) async {
    try {
      final withdrawalDoc = await _firestore
          .collection('withdrawals')
          .doc(withdrawalId)
          .get();
      final merchantId = withdrawalDoc['merchant_id'] as String;
      final amount = withdrawalDoc['amount'] as double;

      await _firestore.collection('withdrawals').doc(withdrawalId).update({
        'status': 'rejected',
        'rejection_reason': reason,
        'rejected_at': FieldValue.serverTimestamp(),
      });

      // Return funds to merchant wallet
      final walletRef = _firestore
          .collection('merchant_wallets')
          .doc(merchantId);
      await walletRef.update({
        'balance': FieldValue.increment(amount),
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to reject withdrawal: $e');
    }
  }

  // ============= ANNOUNCEMENTS MANAGEMENT =============

  Future<List<Announcement>> getAnnouncements() async {
    try {
      final snapshot = await _firestore
          .collection('system_announcements') // Fixed: was 'announcements'
          .orderBy('created_at', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Announcement.fromJson(data, doc.id);
      }).toList();
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch announcements: $e');
    }
  }

  Future<void> createAnnouncement(Announcement announcement) async {
    try {
      await _firestore.collection('announcements').add({
        'title': announcement.title,
        'message': announcement.message,
        'image_url': announcement.imageUrl,
        'recipients': announcement.recipients.toString().split('.').last,
        'is_pinned': announcement.isPinned,
        'status': announcement.status.toString().split('.').last,
        'schedule_time': announcement.scheduleTime?.toIso8601String(),
        'created_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to create announcement: $e');
    }
  }

  Future<void> updateAnnouncement(
    String announcementId,
    Announcement announcement,
  ) async {
    try {
      await _firestore.collection('announcements').doc(announcementId).update({
        'title': announcement.title,
        'message': announcement.message,
        'image_url': announcement.imageUrl,
        'recipients': announcement.recipients.toString().split('.').last,
        'is_pinned': announcement.isPinned,
        'status': announcement.status.toString().split('.').last,
        'schedule_time': announcement.scheduleTime?.toIso8601String(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to update announcement: $e');
    }
  }

  Future<void> deleteAnnouncement(String announcementId) async {
    try {
      await _firestore.collection('announcements').doc(announcementId).delete();
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to delete announcement: $e');
    }
  }

  // ============= PRODUCTS MODERATION =============

  Future<void> flagProduct(
    String productId,
    String reason,
    String severity, // low, medium, high
  ) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'is_flagged': true,
        'flag_reason': reason,
        'flag_severity': severity,
        'flagged_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to flag product: $e');
    }
  }

  Future<void> hideProduct(String productId, String reason) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'is_active': false,
        'hidden_reason': reason,
        'hidden_at': FieldValue.serverTimestamp(),
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to hide product: $e');
    }
  }

  Future<void> unhideProduct(String productId) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'is_active': true,
        'hidden_reason': null,
        'hidden_at': null,
      });
      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to unhide product: $e');
    }
  }

  // ============= AUDIT LOGGING =============

  Future<void> logAdminAction(
    String adminId,
    String action,
    String targetType,
    String targetId,
    Map<String, dynamic>? details,
  ) async {
    try {
      await _firestore.collection('admin_audit_logs').add({
        'admin_id': adminId,
        'action': action,
        'target_type': targetType,
        'target_id': targetId,
        'details': details,
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Logger call removed
    }
  }

  // ============= SETTINGS MANAGEMENT =============

  Future<AdminSettings> getAdminSettings() async {
    try {
      final doc = await _firestore
          .collection('admin_settings')
          .doc('main')
          .get();
      if (doc.exists) {
        return AdminSettings.fromJson(doc.data()!, doc.id);
      }
      // Return default settings if not found
      return AdminSettings(id: 'main');
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to fetch admin settings: $e');
    }
  }

  Future<void> updateAdminSettings(AdminSettings settings) async {
    try {
      // Save to admin_settings/main
      await _firestore
          .collection('admin_settings')
          .doc('main')
          .set(settings.toJson(), SetOptions(merge: true));

      // Also save HMS credentials to app_settings/hms (used by cloud functions and HMSConfigService)
      await _firestore.collection('app_settings').doc('hms').set({
        'app_access_key': settings.hmsAppAccessKey,
        'app_secret': settings.hmsAppSecret,
        'default_room_id': settings.hmsDefaultRoomId,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Logging disabled
    } catch (e) {
      // Logger call removed
      throw Exception('Failed to update admin settings: $e');
    }
  }
}
