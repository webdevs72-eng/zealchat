# Bugfix Requirements Document

## Introduction

The `ProductReview.fromJson()` method crashes with a type casting error ("type Null is not a subtype of String") when Firestore returns null values for required String fields (`productId`, `orderId`, `userId`). This occurs before the existing try/catch fallback can handle it because the generated `_$ProductReviewFromJson()` code immediately throws on cast failure. This bug blocks the review feature from functioning end-to-end and prevents users from submitting product reviews.

## Bug Analysis

### Current Behavior (Defect)

1.1 WHEN Firestore returns null for `product_id` THEN the system crashes with "type Null is not a subtype of String" error during deserialization
1.2 WHEN Firestore returns null for `order_id` THEN the system crashes with "type Null is not a subtype of String" error during deserialization
1.3 WHEN Firestore returns null for `user_id` THEN the system crashes with "type Null is not a subtype of String" error during deserialization
1.4 WHEN the user navigates to order details and submits a review form THEN the review creation fails with an unhandled exception instead of creating a review with default values

### Expected Behavior (Correct)

2.1 WHEN Firestore returns null for `product_id` THEN the system SHALL use an empty string as the default value without crashing
2.2 WHEN Firestore returns null for `order_id` THEN the system SHALL use an empty string as the default value without crashing
2.3 WHEN Firestore returns null for `user_id` THEN the system SHALL use an empty string as the default value without crashing
2.4 WHEN the user navigates to order details and submits a review form THEN the review SHALL be created successfully with safe default values for any missing fields

### Unchanged Behavior (Regression Prevention)

3.1 WHEN Firestore returns valid non-null String values for `product_id`, `order_id`, and `user_id` THEN the system SHALL CONTINUE TO deserialize these fields correctly with their provided values
3.2 WHEN Firestore returns valid optional fields (`title`, `comment`) with null values THEN the system SHALL CONTINUE TO deserialize these fields as null (optional fields remain nullable)
3.3 WHEN Firestore returns valid `rating` values THEN the system SHALL CONTINUE TO use the provided rating (default to 5 only when missing)
3.4 WHEN Firestore returns valid `is_verified`, `helpful_count`, `images`, `created_at`, and `updated_at` fields THEN the system SHALL CONTINUE TO deserialize these fields with their standard defaults when missing
3.5 WHEN the user submits a review with all valid fields populated THEN the system SHALL CONTINUE TO create the review with those exact values unchanged
