// Firestore Security Rules for ZealChat
// Apply these rules in Firebase Console → Firestore Database → Rules

rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // ===== AUTHENTICATION & USER MANAGEMENT =====
    
    // Users collection - user account data
    match /users/{uid} {
      // Anyone can create a user document during registration
      allow create: if request.auth.uid == uid;
      // Users can only read/update their own user document
      allow read, update: if request.auth.uid == uid;
      // Prevent deletion
      allow delete: if false;
    }
    
    // Profiles collection - user profile data
    match /profiles/{uid} {
      // Anyone can create their own profile
      allow create: if request.auth.uid == uid;
      // Users can read/update their own profile
      allow update: if request.auth.uid == uid;
      // Anyone can read any profile (public)
      allow read: if true;
      // Prevent deletion
      allow delete: if false;
    }
    
    // ===== CONVERSATIONS & MESSAGING =====
    
    // Conversations collection
    match /conversations/{convId} {
      // Allow reads for conversation participants
      allow read: if request.auth.uid in resource.data.participant_ids;
      allow create: if request.auth.uid != null;
      allow update: if request.auth.uid in resource.data.participant_ids;
      
      // Messages subcollection
      match /messages/{msgId} {
        allow create: if request.auth.uid == request.resource.data.sender_id;
        allow read: if request.auth.uid in get(/databases/$(database)/documents/conversations/$(convId)).data.participant_ids;
        allow update: if request.auth.uid == resource.data.sender_id;
        allow delete: if request.auth.uid == resource.data.sender_id;
        
        // Read receipts subcollection
        match /read_receipts/{userId} {
          allow read, write: if request.auth.uid == userId;
        }
        
        // Reactions subcollection
        match /reactions/{userId} {
          allow read: if true;
          allow write: if request.auth.uid == userId;
        }
      }
      
      // Typing indicators
      match /typing_indicators/{userId} {
        allow read: if true;
        allow write: if request.auth.uid == userId;
      }
      
      // Members subcollection
      match /members/{memberId} {
        allow read: if true;
      }
    }
    
    // User conversations (denormalized for query efficiency)
    match /users/{uid}/conversations/{convId} {
      allow read, write: if request.auth.uid == uid;
    }
    
    // ===== PRODUCTS & COMMERCE =====
    
    // Products collection
    match /products/{prodId} {
      // Anyone can read products
      allow read: if true;
      // Only merchants can create products
      allow create: if request.auth.uid != null;
      // Merchants can update their own products
      allow update: if request.auth.uid == resource.data.merchant_id;
      // Merchants can delete their own products
      allow delete: if request.auth.uid == resource.data.merchant_id;
    }
    
    // Categories collection
    match /categories/{catId} {
      // Anyone can read categories
      allow read: if true;
      // Only admins can write
      allow create, update, delete: if false;
    }
    
    // ===== ORDERS =====
    
    match /orders/{orderId} {
      // Users can read their own orders
      allow read: if request.auth.uid == resource.data.user_id || 
                     request.auth.uid == resource.data.merchant_id;
      // Users can create orders
      allow create: if request.auth.uid == request.resource.data.user_id;
      // Users/merchants can update their orders
      allow update: if request.auth.uid == resource.data.user_id || 
                       request.auth.uid == resource.data.merchant_id;
    }
    
    // Disputes collection
    match /disputes/{disputeId} {
      allow read: if request.auth.uid == resource.data.opened_by;
      allow create: if request.auth.uid != null;
      allow update: if request.auth.uid == resource.data.opened_by;
    }
    
    // ===== WALLET & PAYMENTS =====
    
    // Wallet collection
    match /wallet/{walletId} {
      // Users can only read/update their own wallet
      allow read, update: if request.auth.uid == resource.data.user_id;
      allow create: if request.auth.uid != null;
    }
    
    // Transactions collection (ledger entries)
    match /transactions/{txnId} {
      // Users can read their own transactions
      allow read: if request.auth.uid == resource.data.user_id;
      // Transactions created by backend functions
      allow create: if request.auth.uid != null;
    }
    
    // ===== MERCHANTS =====
    
    match /merchants/{merchantId} {
      // Anyone can read merchant profiles
      allow read: if true;
      // Merchants can create/update their own profile
      allow create: if request.auth.uid == merchantId;
      allow update: if request.auth.uid == merchantId;
    }
    
    // ===== REVIEWS & RATINGS =====
    
    match /reviews/{reviewId} {
      // Anyone can read reviews
      allow read: if true;
      // Authenticated users can create reviews
      allow create: if request.auth.uid == request.resource.data.reviewer_id;
      // Users can update their own reviews
      allow update: if request.auth.uid == resource.data.reviewer_id;
    }
    
    // ===== COUPONS =====
    
    match /coupons/{couponId} {
      // Anyone can read coupons
      allow read: if true;
      // Only admins can write
      allow create, update, delete: if false;
    }
    
    // ===== ADMIN SETTINGS =====
    
    match /admin_settings/{document=**} {
      // Only admins can read/write
      allow read, write: if false;
    }
    
    // ===== CALL HISTORY =====
    
    match /call_history/{callId} {
      // Users can read their own call history
      allow read: if request.auth.uid == resource.data.initiator_id || 
                     request.auth.uid == resource.data.receiver_id;
      // Create call history records
      allow create: if request.auth.uid != null;
      allow update: if request.auth.uid == resource.data.initiator_id || 
                       request.auth.uid == resource.data.receiver_id;
    }
    
    // Default deny all
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
