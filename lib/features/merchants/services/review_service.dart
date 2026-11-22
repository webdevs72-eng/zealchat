import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review.dart';

/// Service for managing merchant reviews and ratings
class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ReviewService();

  /// Fetch all reviews for a merchant (with user info)
  Future<List<Review>> fetchMerchantReviews(String merchantId, {int limit = 50}) async {
    try {
      final snapshot = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      final reviews = <Review>[];
      for (final doc in snapshot.docs) {
        final reviewData = doc.data();
        
        // Fetch user profile for review author
        String? userName;
        String? userAvatar;
        
        if (reviewData['user_id'] != null) {
          try {
            final userDoc = await _firestore
                .collection('users')
                .doc(reviewData['user_id'])
                .get();
            if (userDoc.exists) {
              userName = userDoc.data()?['full_name'];
              userAvatar = userDoc.data()?['avatar_url'];
            }
          } catch (_) {
            // Silent fail for user profile fetch
          }
        }
        
        final review = Review.fromJson({...reviewData, 'id': doc.id})
            .copyWith(userName: userName, userAvatar: userAvatar);
        reviews.add(review);
      }
      
      return reviews;
    } catch (e) {
      return [];
    }
  }

  /// Fetch average rating and review count for a merchant
  Future<MerchantRating?> getMerchantRating(String merchantId) async {
    try {
      final merchantDoc = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .get();

      if (!merchantDoc.exists) {
        return const MerchantRating(averageRating: 0, totalReviews: 0);
      }

      final data = merchantDoc.data();
      return MerchantRating(
        averageRating: (data?['avg_rating'] as num?)?.toDouble() ?? 0.0,
        totalReviews: (data?['total_reviews'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// Check if user can review a merchant
  Future<bool> canUserReviewMerchant(String userId, String merchantId) async {
    try {
      // Check if user has delivered or completed orders from this merchant
      final ordersSnapshot = await _firestore
          .collection('orders')
          .where('user_id', isEqualTo: userId)
          .where('merchant_id', isEqualTo: merchantId)
          .where('status', whereIn: ['delivered', 'completed'])
          .limit(1)
          .get();

      return ordersSnapshot.docs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Get user's review for a merchant (if exists)
  Future<Review?> getUserReviewForMerchant(String userId, String merchantId) async {
    try {
      final snapshot = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .where('user_id', isEqualTo: userId)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      
      final doc = snapshot.docs.first;
      return Review.fromJson({...doc.data(), 'id': doc.id});
    } catch (_) {
      return null;
    }
  }

  /// Create a new review
  Future<Review> createReview({
    required String userId,
    required String merchantId,
    required String orderId,
    required int rating,
    String? title,
    String? comment,
  }) async {
    try {
      final reviewData = {
        'user_id': userId,
        'order_id': orderId,
        'rating': rating,
        'title': title,
        'comment': comment,
        'is_verified_purchase': true,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .add(reviewData);

      // Update merchant's average rating
      await _updateMerchantRating(merchantId);

      final doc = await docRef.get();
      final data = doc.data();
      if (data == null) throw Exception('Failed to retrieve review after creation');
      return Review.fromJson({...data, 'id': doc.id});
    } catch (e) {
      throw Exception('Failed to create review: $e');
    }
  }

  /// Update an existing review
  Future<Review> updateReview(
    String reviewId,
    String merchantId, {
    int? rating,
    String? title,
    String? comment,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (rating != null) updates['rating'] = rating;
      if (title != null) updates['title'] = title;
      if (comment != null) updates['comment'] = comment;
      updates['updated_at'] = FieldValue.serverTimestamp();

      if (updates.isEmpty) throw Exception('No fields to update');

      await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .doc(reviewId)
          .update(updates);

      // Update merchant's average rating
      await _updateMerchantRating(merchantId);

      final doc = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .doc(reviewId)
          .get();

      final data = doc.data();
      if (data == null) throw Exception('Failed to retrieve review after update');
      return Review.fromJson({...data, 'id': doc.id});
    } catch (e) {
      throw Exception('Failed to update review: $e');
    }
  }

  /// Delete a review
  Future<void> deleteReview(String reviewId, String merchantId) async {
    try {
      await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .doc(reviewId)
          .delete();

      // Update merchant's average rating
      await _updateMerchantRating(merchantId);
    } catch (e) {
      throw Exception('Failed to delete review: $e');
    }
  }

  /// Mark review as helpful
  Future<void> markHelpful(String reviewId, String merchantId) async {
    try {
      await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .doc(reviewId)
          .update({
            'helpful_count': FieldValue.increment(1),
          });
    } catch (_) {
      // Silent fail for analytics
    }
  }

  /// Mark review as unhelpful
  Future<void> markUnhelpful(String reviewId, String merchantId) async {
    try {
      await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .doc(reviewId)
          .update({
            'unhelpful_count': FieldValue.increment(1),
          });
    } catch (_) {
      // Silent fail for analytics
    }
  }

  /// Helper method to update merchant's average rating
  Future<void> _updateMerchantRating(String merchantId) async {
    try {
      final snapshot = await _firestore
          .collection('merchants')
          .doc(merchantId)
          .collection('reviews')
          .get();

      if (snapshot.docs.isEmpty) {
        await _firestore.collection('merchants').doc(merchantId).update({
          'avg_rating': 0,
          'total_reviews': 0,
        });
        return;
      }

      double totalRating = 0;
      for (final doc in snapshot.docs) {
        totalRating += (doc.data()['rating'] as num?)?.toDouble() ?? 0;
      }

      final avgRating = totalRating / snapshot.docs.length;

      await _firestore.collection('merchants').doc(merchantId).update({
        'avg_rating': avgRating,
        'total_reviews': snapshot.docs.length,
      });
    } catch (_) {
      // Silent fail for rating update
    }
  }
}
