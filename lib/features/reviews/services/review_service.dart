
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/product_review.dart';

class ReviewService {
  final FirebaseFirestore _firestore;

  ReviewService(this._firestore);

  FirebaseFirestore get firestore => _firestore;

  Future<List<ProductReview>> fetchProductReviews(String productId,
      {int limit = 20, int offset = 0}) async {
    appLogger.i('Fetching reviews for product: $productId');
    final snapshot = await _firestore
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .get();
    
    appLogger.i('Fetched ${snapshot.docs.length} reviews');
    return snapshot.docs.map((doc) => ProductReview.fromJson({...doc.data(), 'id': doc.id})).toList();
  }

  Future<ProductReview?> fetchUserReviewForOrder(
      String userId, String orderId) async {
    appLogger.i('Checking user review for order: $orderId');
    
    // Query all products' reviews to find the user's review for this order
    final querySnapshot = await _firestore
        .collectionGroup('reviews')
        .where('user_id', isEqualTo: userId)
        .where('order_id', isEqualTo: orderId)
        .limit(1)
        .get();
    
    if (querySnapshot.docs.isEmpty) return null;
    return ProductReview.fromJson({...querySnapshot.docs.first.data(), 'id': querySnapshot.docs.first.id});
  }

  Future<ProductReview> createReview(String productId, Map<String, dynamic> data) async {
    appLogger.i('Creating product review for product: $productId');
    final docRef = await _firestore
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .add(data);
    
    final doc = await docRef.get();
    return ProductReview.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
  }

  Future<List<ProductReview>> fetchUserReviews(String userId,
      {int limit = 20}) async {
    appLogger.i('Fetching reviews by user: $userId');
    final snapshot = await _firestore
        .collectionGroup('reviews')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .limit(limit)
        .get();
    
    return snapshot.docs.map((doc) => ProductReview.fromJson({...doc.data(), 'id': doc.id})).toList();
  }

  Future<Map<String, dynamic>> fetchProductRatingSummary(
      String productId) async {
    final snapshot = await _firestore
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .get();
    
    if (snapshot.docs.isEmpty) {
      return {'average': 0.0, 'count': 0, 'distribution': [0, 0, 0, 0, 0]};
    }
    
    final ratings = snapshot.docs
        .map((doc) => ((doc.data()['rating'] ?? 0) as num).toInt())
        .toList();
    
    final count = ratings.length;
    final average = ratings.reduce((a, b) => a + b) / count;
    final distribution = [0, 0, 0, 0, 0];
    for (final r in ratings) {
      if (r >= 1 && r <= 5) distribution[r - 1]++;
    }
    return {
      'average': double.parse(average.toStringAsFixed(2)),
      'count': count,
      'distribution': distribution,
    };
  }

  Stream<List<ProductReview>> listenToProductReviews(String productId) {
    appLogger.i('Listening to reviews for product: $productId');
    return _firestore
        .collection('products')
        .doc(productId)
        .collection('reviews')
        .orderBy('created_at', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductReview.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }
}
