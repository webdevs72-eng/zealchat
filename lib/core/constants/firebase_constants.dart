/// Firebase Firestore collection and document path constants
class FirebaseConstants {
  // Collection names
  static const String usersCollection = 'users';
  static const String profilesCollection =
      'users'; // Using users collection for all user data
  static const String merchantsCollection = 'merchants';
  static const String productsCollection = 'products';
  static const String categoriesCollection = 'categories';
  static const String ordersCollection = 'orders';
  static const String conversationsCollection = 'conversations';
  static const String messagesCollection = 'messages';
  static const String callHistoryCollection = 'call_history';
  static const String reviewsCollection = 'reviews';
  static const String walletCollection = 'wallet';
  static const String transactionsCollection = 'transactions';
  static const String couponsCollection = 'coupons';
  static const String participantsCollection = 'participants';
  static const String adminSettingsCollection = 'admin_settings';
  static const String merchantFollowsCollection = 'merchant_follows';

  // Document references
  static const String adminSettingsDoc = 'global';

  // User roles
  static const String roleCustomer = 'customer';
  static const String roleMerchant = 'merchant';
  static const String roleAdmin = 'admin';

  // Order statuses
  static const String orderStatusPending = 'pending';
  static const String orderStatusConfirmed = 'confirmed';
  static const String orderStatusProcessing = 'processing';
  static const String orderStatusShipped = 'shipped';
  static const String orderStatusDelivered = 'delivered';
  static const String orderStatusCancelled = 'cancelled';
  static const String orderStatusCompleted = 'completed';

  // Merchant approval statuses
  static const String approvalStatusPending = 'pending';
  static const String approvalStatusApproved = 'approved';
  static const String approvalStatusRejected = 'rejected';
  static const String approvalStatusSuspended = 'suspended';

  // Call statuses
  static const String callStatusInitiated = 'initiated';
  static const String callStatusRinging = 'ringing';
  static const String callStatusConnected = 'connected';
  static const String callStatusEnded = 'ended';
  static const String callStatusMissed = 'missed';
  static const String callStatusDeclined = 'declined';
  static const String callStatusFailed = 'failed';

  // Message types
  static const String messageTypeText = 'text';
  static const String messageTypeImage = 'image';
  static const String messageTypeAudio = 'audio';
  static const String messageTypeFile = 'file';

  // Transaction types
  static const String transactionTypeCredit = 'credit';
  static const String transactionTypeDebit = 'debit';

  // Field names for complex queries
  static const String fieldUserId = 'user_id';
  static const String fieldMerchantId = 'merchant_id';
  static const String fieldProductId = 'product_id';
  static const String fieldOrderId = 'order_id';
  static const String fieldStatus = 'status';
  static const String fieldCreatedAt = 'created_at';
  static const String fieldUpdatedAt = 'updated_at';
  static const String fieldTimestamp = 'timestamp';
  static const String fieldParticipantIds = 'participant_ids';
  static const String fieldApprovalStatus = 'approval_status';
  static const String fieldIsActive = 'is_active';
  static const String fieldRole = 'role';
  static const String fieldIsSuspended = 'is_suspended';
  static const String fieldRating = 'rating';
  static const String fieldComment = 'comment';
  static const String fieldPrice = 'price';
}
