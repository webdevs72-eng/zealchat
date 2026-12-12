/**
 * Order Status Enum
 * Defines all possible order statuses in the system
 */
export enum OrderStatus {
  PAYMENT_PENDING = 'payment_pending',
  PAID = 'paid',
  ACCEPTED = 'accepted',
  REJECTED = 'rejected',
  PREPARING = 'preparing',
  SHIPPED = 'shipped',
  DELIVERED = 'delivered',
  COMPLETED = 'completed',
  CANCELLED = 'cancelled',
  DISPUTED = 'disputed',
  FROZEN = 'frozen',
  REFUNDED = 'refunded',
}

/**
 * Order interface (basic fields used in stats functions)
 */
export interface Order {
  id: string;
  status: string;
  user_id: string;
  merchant_id: string;
  product_id: string;
  total_amount: number;
  merchant_amount: number;
  escrow_amount: number;
  created_at: FirebaseFirestore.Timestamp;
  accepted_at?: FirebaseFirestore.Timestamp;
  responded_at?: FirebaseFirestore.Timestamp;
  shipped_at?: FirebaseFirestore.Timestamp;
  completed_at?: FirebaseFirestore.Timestamp;
  cancelled_at?: FirebaseFirestore.Timestamp;
  expected_delivery_max?: FirebaseFirestore.Timestamp;
  cancellation_reason?: string;
  [key: string]: any; // Allow other fields
}
