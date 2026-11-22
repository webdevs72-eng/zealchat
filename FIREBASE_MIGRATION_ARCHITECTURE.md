# Firebase Migration Architecture Document
## ZealChat Platform - Complete Migration Strategy

**Date:** August 2026  
**Project ID:** flutterpay-b3e07  
**Firebase URL:** https://flutterpay-b3e07-default-rtdb.firebaseio.com

---

## 1. Executive Summary

This document outlines the comprehensive migration from Supabase (PostgreSQL + Auth) to Firebase (Firestore + Auth + RTDB). The platform will use:
- **Firebase Authentication** for user auth (replaces Supabase Auth)
- **Firestore** as primary database for all structured data
- **Firebase Realtime Database** for real-time messaging/chat (optional, can use Firestore)
- **Firebase Cloud Storage** for file uploads (if storage expansion needed)
- **Hive** remains for local caching/offline mode

---

## 2. Architecture Overview

### Current Stack (Supabase)
- Backend: PostgreSQL + Supabase APIs
- Auth: Supabase Auth (email/password)
- Real-time: Supabase Realtime subscriptions
- ORM: Direct SQL queries via supabase_flutter

### New Stack (Firebase)
- Backend: Firestore + Firebase RTDB
- Auth: Firebase Authentication
- Real-time: Firestore listeners + Cloud Firestore subscriptions
- ORM: firebase_core, cloud_firestore packages
- Local Cache: Hive (unchanged)

---

## 3. Firestore Database Structure

### Collections Overview

```
/users
  /{userId}/
    - uid: string
    - email: string
    - username: string
    - full_name: string
    - avatar_url: string (optional)
    - role: enum ['customer', 'merchant', 'admin']
    - is_suspended: boolean
    - account_verified: boolean
    - created_at: timestamp
    - updated_at: timestamp
    - metadata: map

/profiles
  /{userId}/
    - user_id: string
    - phone_number: string
    - bio: string
    - location: string
    - avatar_url: string
    - cover_image_url: string
    - created_at: timestamp
    - updated_at: timestamp

/merchants
  /{merchantId}/
    - user_id: string (reference to /users)
    - store_name: string
    - store_description: string
    - store_logo_url: string
    - approval_status: enum ['pending', 'approved', 'rejected', 'suspended']
    - approval_date: timestamp (nullable)
    - rejection_reason: string (nullable)
    - rating: number
    - total_orders: number
    - created_at: timestamp
    - updated_at: timestamp
    - /products (subcollection)
    - /reviews (subcollection)

/products
  /{productId}/
    - name: string
    - description: string
    - category_id: string
    - merchant_id: string (reference to /merchants)
    - price: number
    - discount_price: number (nullable)
    - stock_quantity: number
    - images: array<string>
    - rating: number
    - total_reviews: number
    - is_active: boolean
    - created_at: timestamp
    - updated_at: timestamp
    - /reviews (subcollection)

/categories
  /{categoryId}/
    - name: string
    - description: string
    - icon_url: string
    - display_order: number
    - created_at: timestamp
    - updated_at: timestamp

/orders
  /{orderId}/
    - user_id: string (reference to /users)
    - merchant_id: string (reference to /merchants)
    - order_number: string (unique)
    - status: enum ['pending', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled', 'completed']
    - items: array<{product_id, quantity, price}>
    - total_amount: number
    - shipping_address: map
    - payment_method: string
    - tracking_number: string (nullable)
    - created_at: timestamp
    - updated_at: timestamp
    - /reviews (subcollection)

/conversations
  /{conversationId}/
    - participant_ids: array<string> (references to /users)
    - last_message: string
    - last_message_timestamp: timestamp
    - is_group: boolean
    - group_name: string (nullable)
    - group_avatar_url: string (nullable)
    - created_at: timestamp
    - updated_at: timestamp
    - /messages (subcollection)

/messages
  /{conversationId}/messages/{messageId}
    - sender_id: string (reference to /users)
    - content: string
    - message_type: enum ['text', 'image', 'audio', 'file']
    - file_url: string (nullable)
    - timestamp: timestamp
    - is_read: boolean
    - edited_at: timestamp (nullable)

/call_history
  /{callId}/
    - conversation_id: string (reference to /conversations)
    - initiator_id: string (reference to /users)
    - call_status: enum ['initiated', 'ringing', 'connected', 'ended', 'missed', 'declined', 'failed']
    - call_type: string (voice/video)
    - started_at: timestamp (nullable)
    - ended_at: timestamp (nullable)
    - duration_seconds: number
    - /participants (subcollection)

/reviews
  /{reviewId}/
    - product_id: string (reference to /products)
    - order_id: string (reference to /orders)
    - user_id: string (reference to /users)
    - merchant_id: string (reference to /merchants)
    - rating: number (1-5)
    - title: string (nullable)
    - comment: string (nullable)
    - images: array<string>
    - is_verified: boolean
    - created_at: timestamp
    - updated_at: timestamp

/wallet
  /{userId}/
    - balance: number
    - currency: string
    - total_earned: number
    - total_spent: number
    - /transactions (subcollection)

/wallet/{userId}/transactions/{transactionId}
    - type: enum ['credit', 'debit']
    - amount: number
    - description: string
    - order_id: string (nullable)
    - timestamp: timestamp

/coupons
  /{couponId}/
    - code: string (unique)
    - discount_percentage: number
    - discount_amount: number (nullable)
    - max_uses: number
    - current_uses: number
    - expiry_date: timestamp
    - applicable_categories: array<string>
    - minimum_order_value: number
    - is_active: boolean
    - created_at: timestamp
    - updated_at: timestamp

/admin_settings
  /global/
    - platform_fee_percentage: number
    - dyte_api_key: string
    - agora_app_id: string
    - maintenance_mode: boolean
    - announcements: array<map>
```


---

## 4. Firestore Security Rules

```firestore
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // ========== USERS COLLECTION ==========
    match /users/{userId} {
      // Authenticated users can read their own profile
      allow read: if request.auth.uid == userId;
      // Only the user can update their own profile
      allow update: if request.auth.uid == userId;
      // Admin can read all user profiles
      allow read: if isAdmin();
      // Admins can update any user
      allow update: if isAdmin();
    }
    
    // ========== PROFILES COLLECTION ==========
    match /profiles/{userId} {
      // Anyone can read public profiles
      allow read: if true;
      // Users can update their own profile
      allow update: if request.auth.uid == userId;
      allow create: if request.auth.uid == userId;
      allow delete: if request.auth.uid == userId || isAdmin();
    }
    
    // ========== MERCHANTS COLLECTION ==========
    match /merchants/{merchantId} {
      // Anyone can read approved merchants
      allow read: if resource.data.approval_status == 'approved';
      // Merchant can read their own data
      allow read: if request.auth.uid == resource.data.user_id;
      // Admin can read all merchants
      allow read: if isAdmin();
      // Admin can update merchants
      allow update: if isAdmin();
      // Merchant can update their own store (non-approval fields)
      allow update: if request.auth.uid == resource.data.user_id 
        && !request.resource.data.keys().hasAll(['approval_status', 'user_id']);
      
      // Products subcollection
      match /products/{productId} {
        allow read: if parent().data.approval_status == 'approved';
        allow create: if request.auth.uid == get(/databases/$(database)/documents/merchants/$(merchantId)).data.user_id;
        allow update: if request.auth.uid == get(/databases/$(database)/documents/merchants/$(merchantId)).data.user_id;
        allow delete: if request.auth.uid == get(/databases/$(database)/documents/merchants/$(merchantId)).data.user_id || isAdmin();
      }
      
      // Reviews subcollection
      match /reviews/{reviewId} {
        allow read: if true;
        allow create: if request.auth != null && resource.data.user_id == request.auth.uid;
        allow update: if request.auth.uid == resource.data.user_id || isAdmin();
        allow delete: if request.auth.uid == resource.data.user_id || isAdmin();
      }
    }
    
    // ========== PRODUCTS COLLECTION ==========
    match /products/{productId} {
      // Anyone can read active products
      allow read: if resource.data.is_active == true;
      // Merchant can create products
      allow create: if request.auth != null && isMerchant(request.auth.uid);
      // Merchant can update their own products
      allow update: if isMerchantProduct(request.auth.uid, productId) || isAdmin();
      allow delete: if isMerchantProduct(request.auth.uid, productId) || isAdmin();
      
      // Reviews subcollection
      match /reviews/{reviewId} {
        allow read: if true;
        allow create: if request.auth != null;
        allow update: if request.auth.uid == resource.data.user_id || isAdmin();
        allow delete: if request.auth.uid == resource.data.user_id || isAdmin();
      }
    }
    
    // ========== ORDERS COLLECTION ==========
    match /orders/{orderId} {
      // Users can read their own orders
      allow read: if request.auth.uid == resource.data.user_id;
      // Merchants can read orders for their products
      allow read: if request.auth.uid == resource.data.merchant_id;
      // Admin can read all orders
      allow read: if isAdmin();
      // Only authenticated users can create orders
      allow create: if request.auth != null;
      // Update by order owner or admin
      allow update: if request.auth.uid == resource.data.user_id || isAdmin();
      // Only admin can delete
      allow delete: if isAdmin();
      
      // Reviews subcollection
      match /reviews/{reviewId} {
        allow read: if true;
        allow create: if request.auth.uid == get(/databases/$(database)/documents/orders/$(orderId)).data.user_id;
        allow update: if request.auth.uid == resource.data.user_id || isAdmin();
        allow delete: if request.auth.uid == resource.data.user_id || isAdmin();
      }
    }
    
    // ========== CONVERSATIONS COLLECTION ==========
    match /conversations/{conversationId} {
      // Participants can read their conversations
      allow read: if request.auth.uid in resource.data.participant_ids;
      allow create: if request.auth != null;
      allow update: if request.auth.uid in resource.data.participant_ids;
      
      // Messages subcollection
      match /messages/{messageId} {
        allow read: if request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participant_ids;
        allow create: if request.auth.uid in get(/databases/$(database)/documents/conversations/$(conversationId)).data.participant_ids;
        allow update: if request.auth.uid == resource.data.sender_id;
        allow delete: if request.auth.uid == resource.data.sender_id || isAdmin();
      }
    }
    
    // ========== REVIEWS COLLECTION ==========
    match /reviews/{reviewId} {
      // Anyone can read reviews
      allow read: if true;
      // Authenticated users can create reviews
      allow create: if request.auth != null;
      // Users can update their own reviews
      allow update: if request.auth.uid == resource.data.user_id || isAdmin();
      allow delete: if request.auth.uid == resource.data.user_id || isAdmin();
    }
    
    // ========== WALLET COLLECTION ==========
    match /wallet/{userId} {
      // Users can read their own wallet
      allow read: if request.auth.uid == userId;
      allow create: if request.auth.uid == userId;
      allow update: if request.auth.uid == userId;
      // Admin can read any wallet
      allow read: if isAdmin();
      
      match /transactions/{transactionId} {
        allow read: if request.auth.uid == userId;
        allow create: if request.auth.uid == userId || isAdmin();
        allow read: if isAdmin();
      }
    }
    
    // ========== COUPONS COLLECTION ==========
    match /coupons/{couponId} {
      // Anyone can read coupons
      allow read: if resource.data.is_active == true;
      // Admin only for create/update/delete
      allow create: if isAdmin();
      allow update: if isAdmin();
      allow delete: if isAdmin();
    }
    
    // ========== ADMIN SETTINGS ==========
    match /admin_settings/{document=**} {
      allow read: if isAdmin();
      allow write: if isAdmin();
    }
    
    // ========== HELPER FUNCTIONS ==========
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isAdmin() {
      return request.auth != null && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    function isMerchant(uid) {
      let userDoc = get(/databases/$(database)/documents/users/$(uid));
      return userDoc.data.role == 'merchant' && userDoc.data.is_suspended == false;
    }
    
    function isMerchantProduct(uid, productId) {
      let productDoc = get(/databases/$(database)/documents/products/$(productId));
      return uid == productDoc.data.merchant_id;
    }
  }
}
```


---

## 5. Migration Data Mapping

### Supabase → Firestore Mapping

| Supabase Table | Firestore Collection | Notes |
|---|---|---|
| auth.users | /users | User auth data + role, suspension status |
| profiles | /profiles | Extended user profile info |
| merchants | /merchants | Store information with approval workflow |
| products | /products | Product catalog with reviews subcollection |
| categories | /categories | Product categories |
| orders | /orders | Order records with items array |
| conversations | /conversations | Chat/messaging conversations |
| messages | /conversations/{id}/messages | Subcollection for better scalability |
| call_history | /call_history | Voice call records |
| call_participants | /call_history/{id}/participants | Subcollection |
| reviews (product_reviews) | /products/{id}/reviews or /reviews | Product reviews |
| reviews (store_reviews) | /merchants/{id}/reviews or /reviews | Store reviews |
| wallet | /wallet/{userId} | User wallet with transactions subcollection |
| coupons | /coupons | Discount codes |
| admin_settings | /admin_settings | Platform configuration |

### Data Type Conversions

| Supabase | Firestore |
|---|---|
| UUID (text) | string |
| TIMESTAMP WITH TIME ZONE | timestamp (Firestore native) |
| INTEGER | number |
| BOOLEAN | boolean |
| TEXT | string |
| JSON/JSONB | map |
| ARRAY | array |
| References (FK) | string (document ID reference) |

---

## 6. Dart Implementation Changes

### Dependencies to Add
```yaml
firebase_core: ^0.24.0 (or latest)
cloud_firestore: ^4.14.0 (or latest)
firebase_auth: ^4.15.0 (or latest)
firebase_database: ^10.3.0 (optional, for RTDB)
firebase_storage: ^11.6.0 (optional, for file storage)
```

### Dependencies to Remove
```yaml
supabase_flutter: (remove)
```

### Architecture Changes

#### Before (Supabase)
```dart
// supabase_config.dart
static const String supabaseUrl = '...';
static const String supabaseAnonKey = '...';

// Used in repositories
final response = await _client.from('orders').select().eq('user_id', userId);
```

#### After (Firebase)
```dart
// firebase_config.dart
Future<void> initializeFirebase() async {
  await Firebase.initializeApp();
}

// Used in repositories
final query = FirebaseFirestore.instance
    .collection('orders')
    .where('user_id', isEqualTo: userId);
```

---

## 7. Provider Architecture Changes

### Auth Providers

**Before (Supabase):**
```dart
final authServiceProvider = Provider<AuthService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthService(client);
});

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.valueOrNull?.session?.user;
});
```

**After (Firebase):**
```dart
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

final currentUserProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});
```

### Data Providers

**Before (Supabase):**
```dart
final productReviewsProvider = StreamProvider.family<List<ProductReview>, String>(
  (ref, productId) {
    return ref.watch(reviewRepositoryProvider)
        .watchProductReviews(productId);
  }
);
```

**After (Firebase):**
```dart
final productReviewsProvider = StreamProvider.family<List<ProductReview>, String>(
  (ref, productId) {
    return FirebaseFirestore.instance
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductReview.fromJson(doc.data()))
            .toList());
  }
);
```

---

## 8. Service Layer Changes

### Authentication Service

**Before (Supabase):**
```dart
Future<AuthResponse> signUpWithEmail({...}) async {
  return await _client.auth.signUp(...);
}
```

**After (Firebase):**
```dart
Future<UserCredential> signUpWithEmail({...}) async {
  final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(...);
  // Also create user document in Firestore
  await FirebaseFirestore.instance.collection('users').doc(credential.user!.uid).set({...});
  return credential;
}
```

### Repository Changes

**Before (Supabase):**
```dart
Future<UserProfile?> fetchUserProfile(String userId) async {
  final response = await _client.from('profiles')
      .select().eq('id', userId).single();
  return UserProfile.fromJson(response);
}
```

**After (Firebase):**
```dart
Future<UserProfile?> fetchUserProfile(String userId) async {
  final doc = await FirebaseFirestore.instance
      .collection('profiles')
      .doc(userId)
      .get();
  return doc.exists ? UserProfile.fromJson(doc.data()!) : null;
}
```

---

## 9. Real-time Implementation

### Messaging (Firestore Listeners)

**Before (Supabase Realtime):**
```dart
_client.from('messages')
    .on(RealtimeListenTypes.all, 
        ProtocolAction.subscribe, 
        (payload) { /* handle */ })
    .subscribe();
```

**After (Firestore Listeners):**
```dart
FirebaseFirestore.instance
    .collection('conversations')
    .doc(conversationId)
    .collection('messages')
    .orderBy('timestamp', descending: true)
    .snapshots()
    .listen((snapshot) {
      // Handle real-time updates
    });
```

---

## 10. Migration Execution Plan

### Phase 1: Setup (Week 1)
- [ ] Add Firebase dependencies
- [ ] Create Firebase project configuration
- [ ] Set up Firestore database
- [ ] Deploy security rules
- [ ] Create Firebase config files

### Phase 2: Authentication (Week 1-2)
- [ ] Implement Firebase Auth service
- [ ] Migrate auth providers
- [ ] Update login/register screens
- [ ] Test auth flow

### Phase 3: Data Migration (Week 2-3)
- [ ] Migrate users → /users collection
- [ ] Migrate profiles → /profiles collection
- [ ] Migrate merchants → /merchants collection
- [ ] Migrate products → /products collection
- [ ] Migrate orders → /orders collection
- [ ] Migrate reviews → /reviews collection
- [ ] Verify data integrity

### Phase 4: Feature Migration (Week 3-4)
- [ ] Update repositories to use Firestore
- [ ] Update providers for Firestore
- [ ] Migrate messaging system
- [ ] Migrate wallet system
- [ ] Migrate admin features

### Phase 5: Testing & Deployment (Week 4-5)
- [ ] Unit tests for all services
- [ ] Integration tests
- [ ] UAT
- [ ] Production deployment

---

## 11. Rollback Plan

- Keep Supabase running in parallel for 2 weeks
- Dual-write to both systems during transition
- Point DNS to Firebase once stable
- Keep Supabase backups for 30 days

---

## 12. Key Considerations

### Costs
- Firebase pricing: Pay per operation (reads/writes/deletes)
- Firestore: ~$0.06 per 100K reads
- Consider implementing caching/batching to reduce read operations

### Performance
- Firestore has 1 write per second per document limitation
- Use sharding for high-write collections
- Implement client-side caching with Hive

### Security
- RLS equivalent through Firestore Security Rules
- API keys included in google-services.json are safe (restricted to Firestore)
- Implement custom claims for admin/merchant roles

### Scalability
- Firestore automatically scales
- Use composite indexes for complex queries
- Consider Firebase Extensions for advanced features

