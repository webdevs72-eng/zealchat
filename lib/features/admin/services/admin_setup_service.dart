import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/logger.dart';
import '../../../core/services/fcm_service.dart';

class AdminSetupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Creates sample categories for the platform (updated structure)
  Future<void> createSampleCategories() async {
    try {
      // First, clear existing categories
      final existingCategories = await _firestore.collection('categories').get();
      final batch = _firestore.batch();
      
      for (var doc in existingCategories.docs) {
        batch.delete(doc.reference);
      }
      
      // Create new categories with proper slug field
      final categories = [
        {
          'name': 'Electronics',
          'slug': 'electronics',
          'description': 'Electronic devices, gadgets, and tech accessories',
          'icon_url': null,
          'is_active': true,
          'sort_order': 1,
        },
        {
          'name': 'Fashion & Apparel',
          'slug': 'fashion-apparel',
          'description': 'Clothing, shoes, bags, and fashion accessories',
          'icon_url': null,
          'is_active': true,
          'sort_order': 2,
        },
        {
          'name': 'Home & Living',
          'slug': 'home-living',
          'description': 'Furniture, home decor, and household appliances',
          'icon_url': null,
          'is_active': true,
          'sort_order': 3,
        },
        {
          'name': 'Beauty & Personal Care',
          'slug': 'beauty-personal-care',
          'description': 'Cosmetics, skincare, and personal hygiene products',
          'icon_url': null,
          'is_active': true,
          'sort_order': 4,
        },
        {
          'name': 'Sports & Fitness',
          'slug': 'sports-fitness',
          'description': 'Sports equipment, fitness gear, and outdoor activities',
          'icon_url': null,
          'is_active': true,
          'sort_order': 5,
        },
        {
          'name': 'Food & Beverages',
          'slug': 'food-beverages',
          'description': 'Groceries, snacks, drinks, and food products',
          'icon_url': null,
          'is_active': true,
          'sort_order': 6,
        },
        {
          'name': 'Books & Stationery',
          'slug': 'books-stationery',
          'description': 'Books, magazines, office supplies, and stationery',
          'icon_url': null,
          'is_active': true,
          'sort_order': 7,
        },
        {
          'name': 'Toys & Games',
          'slug': 'toys-games',
          'description': 'Toys, games, and entertainment for all ages',
          'icon_url': null,
          'is_active': true,
          'sort_order': 8,
        },
      ];

      for (var category in categories) {
        final docRef = _firestore.collection('categories').doc();
        batch.set(docRef, {
          ...category,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      appLogger.i('✅ Created 8 updated categories with proper slugs');
    } catch (e) {
      appLogger.e('Failed to create categories', error: e);
      rethrow;
    }
  }

  /// Promotes current user to admin with full permissions
  Future<void> promoteUserToAdmin(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'is_admin': true,
        'admin_since': FieldValue.serverTimestamp(),
        'admin_permissions': [
          'manage_categories',
          'manage_products',
          'manage_merchants',
          'manage_stores',
          'manage_coupons',
          'manage_users',
          'view_analytics',
          'manage_orders',
          'manage_disputes',
          'manage_payments',
          'manage_reviews',
          'system_settings',
        ],
      });
      appLogger.i('✅ User promoted to admin with full permissions');
    } catch (e) {
      appLogger.e('Failed to promote user to admin', error: e);
      rethrow;
    }
  }

  /// Creates Elite Gear Electronics store for current user (owner)
  /// and placeholder stores without owners
  Future<void> createStoresForTesting(String currentUserId) async {
    try {
      final batch = _firestore.batch();
      
      // Get Electronics category
      final categoriesSnapshot = await _firestore
          .collection('categories')
          .where('slug', isEqualTo: 'electronics')
          .limit(1)
          .get();
      
      String? electronicsCategoryId;
      if (categoriesSnapshot.docs.isNotEmpty) {
        electronicsCategoryId = categoriesSnapshot.docs.first.id;
      }
      
      // Get Fashion category
      final fashionSnapshot = await _firestore
          .collection('categories')
          .where('slug', isEqualTo: 'fashion-apparel')
          .limit(1)
          .get();
      
      String? fashionCategoryId;
      if (fashionSnapshot.docs.isNotEmpty) {
        fashionCategoryId = fashionSnapshot.docs.first.id;
      }
      
      // Get Home & Living category
      final homeSnapshot = await _firestore
          .collection('categories')
          .where('slug', isEqualTo: 'home-living')
          .limit(1)
          .get();
      
      String? homeCategoryId;
      if (homeSnapshot.docs.isNotEmpty) {
        homeCategoryId = homeSnapshot.docs.first.id;
      }
      
      // 1. Elite Gear Electronics - OWNED BY CURRENT USER
      final eliteGearRef = _firestore.collection('merchants').doc(currentUserId);
      batch.set(eliteGearRef, {
        'id': currentUserId,
        'business_name': 'Elite Gear Electronics',
        'business_description': 'Premium electronics, smartphones, laptops, and tech accessories. Authorized dealer for all major brands with warranty support.',
        'business_logo_url': null,
        'business_banner_url': null,
        'business_address': '42 Lekki Phase 1, Lagos, Nigeria',
        'business_email': 'contact@elitegear.ng',
        'business_phone': '+234 701 234 5601',
        'status': 'approved',
        'verification_documents': [],
        'is_sponsored': false,
        'is_featured': true,
        'category_id': electronicsCategoryId,
        'operating_hours': {
          'monday': {'open': '09:00', 'close': '18:00'},
          'tuesday': {'open': '09:00', 'close': '18:00'},
          'wednesday': {'open': '09:00', 'close': '18:00'},
          'thursday': {'open': '09:00', 'close': '18:00'},
          'friday': {'open': '09:00', 'close': '18:00'},
          'saturday': {'open': '10:00', 'close': '16:00'},
          'sunday': {'closed': true},
        },
        'is_vacation_mode': false,
        'vacation_message': null,
        'delivery_locations': ['Lagos', 'Abuja', 'Port Harcourt', 'Ibadan'],
        'rating': 4.8,
        'total_reviews': 0,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'submitted_at': FieldValue.serverTimestamp(),
        'reviewed_at': FieldValue.serverTimestamp(),
        'reviewed_by': 'admin',
        'rejection_reason': null,
      });
      
      // Update user profile to mark as merchant
      final userRef = _firestore.collection('users').doc(currentUserId);
      batch.update(userRef, {
        'is_merchant': true,
        'merchant_id': currentUserId,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Create/update profile for current user
      final profileRef = _firestore.collection('users').doc(currentUserId);
      batch.set(
        profileRef,
        {
          'id': currentUserId,
          'is_merchant': true,
          'merchant_id': currentUserId,
          'updated_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      
      // Create wallet for current user merchant
      final walletRef = _firestore.collection('wallet_balances').doc(currentUserId);
      batch.set(
        walletRef,
        {
          'balance': 0.0,
          'currency': 'NGN',
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      
      // 2. StyleHub Fashion Boutique - NO OWNER (placeholder)
      final styleHubId = 'placeholder_stylehub_${DateTime.now().millisecondsSinceEpoch}';
      final styleHubRef = _firestore.collection('merchants').doc(styleHubId);
      batch.set(styleHubRef, {
        'id': styleHubId,
        'business_name': 'StyleHub Fashion Boutique',
        'business_description': 'Curated fashion collection featuring local and international brands. Premium clothing, shoes, and accessories.',
        'business_logo_url': null,
        'business_banner_url': null,
        'business_address': '15 Adeniran Ogunsanya Street, Surulere, Lagos',
        'business_email': 'info@stylehub.ng',
        'business_phone': '+234 702 345 6702',
        'status': 'approved',
        'verification_documents': [],
        'is_sponsored': false,
        'is_featured': false,
        'category_id': fashionCategoryId,
        'operating_hours': {
          'monday': {'open': '10:00', 'close': '19:00'},
          'tuesday': {'open': '10:00', 'close': '19:00'},
          'wednesday': {'open': '10:00', 'close': '19:00'},
          'thursday': {'open': '10:00', 'close': '19:00'},
          'friday': {'open': '10:00', 'close': '19:00'},
          'saturday': {'open': '10:00', 'close': '17:00'},
          'sunday': {'closed': true},
        },
        'is_vacation_mode': false,
        'vacation_message': null,
        'delivery_locations': ['Lagos'],
        'rating': 4.6,
        'total_reviews': 0,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'submitted_at': FieldValue.serverTimestamp(),
        'reviewed_at': FieldValue.serverTimestamp(),
        'reviewed_by': 'admin',
        'rejection_reason': null,
      });
      
      // 3. HomeNest Living Solutions - NO OWNER (placeholder)
      final homeNestId = 'placeholder_homenest_${DateTime.now().millisecondsSinceEpoch}';
      final homeNestRef = _firestore.collection('merchants').doc(homeNestId);
      batch.set(homeNestRef, {
        'id': homeNestId,
        'business_name': 'HomeNest Living Solutions',
        'business_description': 'Complete home solutions - furniture, decor, appliances, and smart home devices. Quality guaranteed.',
        'business_logo_url': null,
        'business_banner_url': null,
        'business_address': '88 Ikorodu Road, Anthony, Lagos',
        'business_email': 'hello@homenest.ng',
        'business_phone': '+234 703 456 7803',
        'status': 'approved',
        'verification_documents': [],
        'is_sponsored': false,
        'is_featured': false,
        'category_id': homeCategoryId,
        'operating_hours': {
          'monday': {'open': '08:00', 'close': '18:00'},
          'tuesday': {'open': '08:00', 'close': '18:00'},
          'wednesday': {'open': '08:00', 'close': '18:00'},
          'thursday': {'open': '08:00', 'close': '18:00'},
          'friday': {'open': '08:00', 'close': '18:00'},
          'saturday': {'open': '09:00', 'close': '15:00'},
          'sunday': {'closed': true},
        },
        'is_vacation_mode': false,
        'vacation_message': null,
        'delivery_locations': ['Lagos', 'Abuja'],
        'rating': 4.7,
        'total_reviews': 0,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'submitted_at': FieldValue.serverTimestamp(),
        'reviewed_at': FieldValue.serverTimestamp(),
        'reviewed_by': 'admin',
        'rejection_reason': null,
      });

      await batch.commit();
      appLogger.i('✅ Created Elite Gear Electronics for current user + 2 placeholder stores');
    } catch (e) {
      appLogger.e('Failed to create stores', error: e);
      rethrow;
    }
  }

  /// Creates sample products for each store
  Future<void> createSampleProducts(String currentUserId) async {
    try {
      final batch = _firestore.batch();
      
      // Sample products for Elite Gear Electronics (current user's store)
      final eliteGearProducts = [
        {
          'merchant_id': currentUserId,
          'merchant_name': 'Elite Gear Electronics',
          'name': 'Samsung Galaxy S24 Ultra',
          'description': '200MP camera, 6.9" dynamic AMOLED display, Snapdragon 8 Gen 3 Leading Version, 12GB RAM, 256GB storage',
          'category_id': 'electronics',
          'price': 899999.00,
          'currency': 'NGN',
          'stock': 25,
          'rating': 4.9,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'SAM-S24U-001',
          'warranty_months': 12,
          'warranty_description': '12 months manufacturer warranty',
          'shipping_info': 'Free delivery in Lagos, 2-3 business days',
          'features': ['200MP Main Camera', '6.9" AMOLED Display', 'Snapdragon 8 Gen 3', '12GB RAM', '5000mAh Battery'],
        },
        {
          'merchant_id': currentUserId,
          'merchant_name': 'Elite Gear Electronics',
          'name': 'Apple MacBook Pro 16" M3 Max',
          'description': 'Apple M3 Max chip, 36GB Unified Memory, 512GB SSD, Space Black. Perfect for professionals and developers.',
          'category_id': 'electronics',
          'price': 2499999.00,
          'currency': 'NGN',
          'stock': 8,
          'rating': 4.8,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'APL-MBP-M3-16',
          'warranty_months': 12,
          'warranty_description': '12 months AppleCare coverage included',
          'shipping_info': 'Free delivery across Nigeria, 3-5 business days',
          'features': ['Apple M3 Max', '36GB Memory', '512GB SSD', '16" Liquid Retina XDR', 'ProMotion 120Hz'],
        },
        {
          'merchant_id': currentUserId,
          'merchant_name': 'Elite Gear Electronics',
          'name': 'Sony WH-1000XM5 Headphones',
          'description': 'Industry-leading noise cancellation, 30-hour battery life, exceptional sound quality, comfortable fit',
          'category_id': 'electronics',
          'price': 149999.00,
          'currency': 'NGN',
          'stock': 45,
          'rating': 4.7,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'SONY-WH-1000XM5',
          'warranty_months': 24,
          'warranty_description': '24 months international warranty',
          'shipping_info': 'Free delivery, next day available in Lagos',
          'features': ['Active Noise Cancelling', '30-hour Battery', 'Touch Controls', 'Multipoint Connection', 'Premium Sound'],
        },
        {
          'merchant_id': currentUserId,
          'merchant_name': 'Elite Gear Electronics',
          'name': 'iPad Pro 12.9" M2',
          'description': '12.9" Liquid Retina XDR display, Apple M2 chip, 256GB storage, WiFi + Cellular',
          'category_id': 'electronics',
          'price': 799999.00,
          'currency': 'NGN',
          'stock': 15,
          'rating': 4.6,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'APL-IPAD-12-M2',
          'warranty_months': 12,
          'warranty_description': '12 months AppleCare coverage',
          'shipping_info': 'Free delivery, 2-3 business days',
          'features': ['12.9" Liquid Retina XDR', 'Apple M2', '256GB Storage', 'WiFi + 5G Cellular', 'ProMotion 120Hz'],
        },
      ];

      // Products for StyleHub Fashion Boutique (placeholder)
      final styleHubProducts = [
        {
          'merchant_id': 'placeholder_stylehub',
          'merchant_name': 'StyleHub Fashion Boutique',
          'name': 'Premium Ankara Print Dress',
          'description': 'Beautiful traditional African Ankara print dress, comfortable fit, high-quality fabric. Available in multiple colors and sizes.',
          'category_id': 'fashion-apparel',
          'price': 25999.00,
          'currency': 'NGN',
          'stock': 87,
          'rating': 4.6,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'ANKARA-DRESS-001',
          'sizes': ['XS', 'S', 'M', 'L', 'XL', 'XXL'],
          'colors': ['Blue', 'Red', 'Green', 'Yellow', 'Purple'],
          'material': '100% Cotton',
          'care_instructions': 'Hand wash or gentle machine wash, hang dry',
        },
        {
          'merchant_id': 'placeholder_stylehub',
          'merchant_name': 'StyleHub Fashion Boutique',
          'name': 'Italian Leather Handbag',
          'description': 'Genuine Italian leather, premium quality, timeless design, perfect for professional and casual occasions',
          'category_id': 'fashion-apparel',
          'price': 89999.00,
          'currency': 'NGN',
          'stock': 34,
          'rating': 4.8,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'LEATHER-BAG-001',
          'material': '100% Genuine Italian Leather',
          'warranty_months': 60,
          'warranty_description': 'Lifetime warranty on stitching and material defects',
          'colors': ['Black', 'Brown', 'Tan', 'Burgundy'],
          'features': ['Handcrafted', 'Premium Lining', 'Multiple Compartments', 'Adjustable Strap'],
        },
        {
          'merchant_id': 'placeholder_stylehub',
          'merchant_name': 'StyleHub Fashion Boutique',
          'name': 'Designer Running Shoes',
          'description': 'Cushioned sole for comfort, breathable mesh upper, perfect for gym workouts and casual wear',
          'category_id': 'fashion-apparel',
          'price': 45999.00,
          'currency': 'NGN',
          'stock': 156,
          'rating': 4.5,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'SHOES-RUN-001',
          'sizes': ['35', '36', '37', '38', '39', '40', '41', '42', '43', '44', '45', '46'],
          'colors': ['Black', 'White', 'Blue', 'Red', 'Grey'],
          'material': 'Mesh + Rubber',
          'features': ['Memory Foam Insole', 'Breathable Mesh', 'Lightweight', 'Non-slip Sole'],
        },
      ];

      // Products for HomeNest Living Solutions (placeholder)
      final homeNestProducts = [
        {
          'merchant_id': 'placeholder_homenest',
          'merchant_name': 'HomeNest Living Solutions',
          'name': 'Smart TV 55" 4K Ultra HD',
          'description': 'LG 55" 4K UHD display, Smart OS, HDR support, 60Hz refresh rate, sleek design. Perfect for your living room.',
          'category_id': 'home-living',
          'price': 349999.00,
          'currency': 'NGN',
          'stock': 18,
          'rating': 4.7,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'TV-4K-55-LG',
          'warranty_months': 24,
          'warranty_description': '2 years comprehensive warranty including panel replacement',
          'installation': 'Free professional installation and wall mounting included',
          'features': ['55" 4K Display', 'Smart TV OS', 'HDR Support', '60Hz Refresh', 'Multiple HDMI Ports'],
        },
        {
          'merchant_id': 'placeholder_homenest',
          'merchant_name': 'HomeNest Living Solutions',
          'name': 'Premium Leather Sofa Set',
          'description': 'Genuine leather sofa set, comfortable seating for 6 people, modern design with reclining function',
          'category_id': 'home-living',
          'price': 599999.00,
          'currency': 'NGN',
          'stock': 8,
          'rating': 4.8,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'SOFA-LEATHER-001',
          'material': '100% Genuine Leather + Oak Wood Frame',
          'colors': ['Black', 'Brown', 'Cream', 'Burgundy'],
          'warranty_months': 120,
          'warranty_description': 'Lifetime warranty on frame and seams',
          'features': ['Reclining Function', 'Premium Padding', 'Durable Frame', 'Easy Cleaning'],
          'shipping_info': 'Free delivery and assembly included',
        },
        {
          'merchant_id': 'placeholder_homenest',
          'merchant_name': 'HomeNest Living Solutions',
          'name': 'Smart Coffee Maker with WiFi',
          'description': 'Programmable smart coffee maker, 12-cup capacity, WiFi enabled for app control, stainless steel body',
          'category_id': 'home-living',
          'price': 79999.00,
          'currency': 'NGN',
          'stock': 42,
          'rating': 4.6,
          'total_reviews': 0,
          'is_active': true,
          'images': [],
          'sku': 'COFFEE-SMART-WIFI',
          'warranty_months': 24,
          'warranty_description': '2 years extended warranty',
          'features': ['WiFi App Control', 'Programmable Timer', 'Auto Shutoff', 'Temperature Control', '12-cup Capacity'],
        },
      ];

      // Add Elite Gear products
      for (var product in eliteGearProducts) {
        final docRef = _firestore.collection('products').doc();
        batch.set(docRef, {
          ...product,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      // Add StyleHub products
      for (var product in styleHubProducts) {
        final docRef = _firestore.collection('products').doc();
        batch.set(docRef, {
          ...product,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      // Add HomeNest products
      for (var product in homeNestProducts) {
        final docRef = _firestore.collection('products').doc();
        batch.set(docRef, {
          ...product,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      appLogger.i('✅ Created 11 sample products (4 Elite Gear + 3 StyleHub + 3 HomeNest)');
    } catch (e) {
      appLogger.e('Failed to create products', error: e);
      rethrow;
    }
  }

  /// Make current user admin with full permissions (creates all required documents)
  Future<void> makeCurrentUserAdmin(String userId) async {
    try {
      appLogger.i('========== MAKE ADMIN START ==========');
      appLogger.i('🚀 Making user admin: $userId');
      
      // Get user data for email
      appLogger.i('📋 Fetching user document...');
      final userDoc = await _firestore.collection('users').doc(userId).get();
      
      if (!userDoc.exists) {
        appLogger.e('❌ User document does not exist in /users collection');
        throw Exception('User document not found. Please ensure you are logged in correctly.');
      }
      
      final userData = userDoc.data();
      final userEmail = userData?['email'] ?? 'unknown@example.com';
      appLogger.i('✅ User document found. Email: $userEmail');
      
      // Step 1: Create admin document in /admins collection
      appLogger.i('📋 Step 1/3: Creating admin document in /admins collection...');
      appLogger.i('   User ID: $userId');
      appLogger.i('   Email: $userEmail');
      appLogger.i('   Role: super_admin');
      
      final adminData = {
        'uid': userId,
        'email': userEmail,
        'role': 'super_admin',
        'permissions': [
          'view_dashboard',
          'view_users',
          'manage_users',
          'view_transactions',
          'manage_transactions',
          'view_reports',
          'update_config',
          'update_profit_settings',
          'manage_admins',
          'view_system_health',
        ],
        'is_active': true,
        'created_at': FieldValue.serverTimestamp(),
        'created_by': 'self_service',
      };
      
      await _firestore.collection('admins').doc(userId).set(
        adminData,
        SetOptions(merge: true),
      );
      
      appLogger.i('✅ Admin document created/updated in /admins/$userId');
      
      // Verify admin document was created
      appLogger.i('📋 Step 2/3: Verifying admin document...');
      final adminDoc = await _firestore.collection('admins').doc(userId).get();
      if (adminDoc.exists) {
        appLogger.i('✅ Admin document verified! Data: ${adminDoc.data()}');
      } else {
        appLogger.e('❌ Admin document was NOT created!');
        throw Exception('Admin document creation failed verification');
      }
      
      // Step 3: Update user document in /users collection
      appLogger.i('📋 Step 3/3: Updating user document in /users collection...');
      await _firestore.collection('users').doc(userId).update({
        'role': 'admin',
        'is_admin': true,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      appLogger.i('✅ User document updated in /users/$userId');
      
      // Verify user update
      final updatedUserDoc = await _firestore.collection('users').doc(userId).get();
      final updatedUserData = updatedUserDoc.data();
      appLogger.i('✅ User verification: role=${updatedUserData?['role']}, is_admin=${updatedUserData?['is_admin']}');
      
      appLogger.i('========== MAKE ADMIN SUCCESS ==========');
      appLogger.i('🎉 User $userId is now a super_admin with full permissions!');
      appLogger.i('📊 Admin document path: /admins/$userId');
      appLogger.i('📊 Permissions granted: ${adminData['permissions']}');
      
      // Step 4: Subscribe user to 'admins' FCM topic
      appLogger.i('📋 Step 4/4: Subscribing to admin notifications...');
      try {
        await FCMService().updateAdminTopicSubscription();
        appLogger.i('✅ Subscribed to admin FCM topic');
      } catch (e) {
        appLogger.w('⚠️ Failed to subscribe to admin topic: $e');
        // Don't fail the whole operation if FCM subscription fails
      }
    } catch (e, stackTrace) {
      appLogger.e('========== MAKE ADMIN FAILED ==========');
      appLogger.e('❌ Error making user admin: $e');
      appLogger.e('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Complete platform setup for testing
  /// Makes current user owner of Elite Gear Electronics + admin
  Future<void> setupPlatformForTesting(String userId) async {
    try {
      appLogger.i('🚀 Starting platform setup for user: $userId');
      
      // Step 1: Give full admin permissions
      appLogger.i('📋 Step 1/4: Promoting user to admin with full permissions...');
      await promoteUserToAdmin(userId);
      
      // Step 2: Create/update categories
      appLogger.i('📋 Step 2/4: Creating updated categories...');
      await createSampleCategories();
      
      // Step 3: Create stores (Elite Gear for current user, others as placeholders)
      appLogger.i('📋 Step 3/4: Creating stores (Elite Gear Electronics for you)...');
      await createStoresForTesting(userId);
      
      // Step 4: Create sample products
      appLogger.i('📋 Step 4/4: Creating sample products...');
      await createSampleProducts(userId);
      
      appLogger.i('✅ Platform setup completed successfully!');
      appLogger.i('🎉 You are now:');
      appLogger.i('   - Admin with full permissions');
      appLogger.i('   - Owner of Elite Gear Electronics store');
      appLogger.i('   - Have 4 sample products in your store');
      appLogger.i('   - Ready to manage the platform!');
    } catch (e) {
      appLogger.e('Platform setup failed', error: e);
      rethrow;
    }
  }
}
