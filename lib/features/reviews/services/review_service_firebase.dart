import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';

class ReviewService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ReviewService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  // Fetch product reviews
  Future<List<Map<String, dynamic>>> fetchProductReviews(String productId) async {
    appLogger.i('Fetching reviews for product: $productId');
    final snapshot = await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .collection(FirebaseConstants.reviewsCollection)
        .orderBy('created_at', descending: true)
        .get();
    
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  // Stream product reviews
  Stream<List<Map<String, dynamic>>> streamProductReviews(String productId) {
    appLogger.i('Streaming reviews for product: $productId');
    return _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .collection(FirebaseConstants.reviewsCollection)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  // Create review
  Future<String> createReview({
    required String productId,
    required String orderId,
    required int rating,
    String? title,
    String? comment,
    List<String> images = const [],
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    
    appLogger.i('Creating review for product: $productId by user: ${user.uid}');
    
    // Get product to find merchant
    final productDoc = await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .get();
    
    if (!productDoc.exists) throw Exception('Product not found');
    
    final merchantId = productDoc.data()?['merchant_id'];
    
    final data = <String, dynamic>{
      'product_id': productId,
      'order_id': orderId,
      'user_id': user.uid,
      'merchant_id': merchantId,
      'rating': rating,
      'title': title,
      'comment': comment,
      'images': images,
      'is_verified': true,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    
    final doc = await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .collection(FirebaseConstants.reviewsCollection)
        .add(data);
    
    // Update product rating
    await _updateProductRating(productId);
    
    appLogger.i('Review created: ${doc.id}');
    return doc.id;
  }

  // Update review
  Future<void> updateReview({
    required String productId,
    required String reviewId,
    int? rating,
    String? title,
    String? comment,
    List<String>? images,
  }) async {
    appLogger.i('Updating review: $reviewId');
    final data = <String, dynamic>{
      'updated_at': FieldValue.serverTimestamp(),
    };
    
    if (rating != null) data['rating'] = rating;
    if (title != null) data['title'] = title;
    if (comment != null) data['comment'] = comment;
    if (images != null) data['images'] = images;
    
    await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .collection(FirebaseConstants.reviewsCollection)
        .doc(reviewId)
        .update(data);
    
    await _updateProductRating(productId);
  }

  // Delete review
  Future<void> deleteReview(String productId, String reviewId) async {
    appLogger.i('Deleting review: $reviewId');
    await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .collection(FirebaseConstants.reviewsCollection)
        .doc(reviewId)
        .delete();
    
    await _updateProductRating(productId);
  }

  // Get product rating summary
  Future<Map<String, dynamic>> getProductRatingSummary(String productId) async {
    appLogger.i('Getting rating summary for product: $productId');
    
    final snapshot = await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .collection(FirebaseConstants.reviewsCollection)
        .get();
    
    if (snapshot.docs.isEmpty) {
      return {
        'average_rating': 0.0,
        'total_reviews': 0,
        'rating_distribution': {1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
      };
    }
    
    final reviews = snapshot.docs.map((doc) => doc.data()).toList();
    final ratings = reviews.map((r) => (r['rating'] as int)).toList();
    final average = ratings.reduce((a, b) => a + b) / ratings.length;
    
    final distribution = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (final rating in ratings) {
      distribution[rating] = (distribution[rating] ?? 0) + 1;
    }
    
    return {
      'average_rating': average,
      'total_reviews': reviews.length,
      'rating_distribution': distribution
    };
  }

  // Update product rating (internal)
  Future<void> _updateProductRating(String productId) async {
    final summary = await getProductRatingSummary(productId);
    await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .update({
          'rating': summary['average_rating'],
          'total_reviews': summary['total_reviews'],
        });
  }

  // Get user reviews
  Future<List<Map<String, dynamic>>> getUserReviews(String userId) async {
    appLogger.i('Fetching reviews for user: $userId');
    final snapshot = await _firestore
        .collection(FirebaseConstants.reviewsCollection)
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .get();
    
    return snapshot.docs.map((doc) => doc.data()).toList();
  }
}
