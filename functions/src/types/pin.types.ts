/**
 * PIN Security System Type Definitions
 * 
 * 4-digit PIN for securing bill payment transactions
 */

import { Timestamp } from 'firebase-admin/firestore';

// ============================================================================
// User PIN Storage (in users collection)
// ============================================================================

export interface UserPIN {
  pin_hash: string; // Hashed 4-digit PIN
  pin_set_at: Timestamp;
  pin_last_changed?: Timestamp;
  pin_failed_attempts?: number;
  pin_locked_until?: Timestamp; // Temporary lock after too many failed attempts
}

// ============================================================================
// API Request/Response Types
// ============================================================================

export interface SetPINRequest {
  pin: string; // 4-digit PIN
  confirm_pin?: string; // Optional confirmation
}

export interface SetPINResponse {
  success: boolean;
  message: string;
}

export interface ChangePINRequest {
  old_pin: string;
  new_pin: string;
  confirm_new_pin?: string;
}

export interface ChangePINResponse {
  success: boolean;
  message: string;
}

export interface VerifyPINRequest {
  pin: string;
}

export interface VerifyPINResponse {
  valid: boolean;
  locked?: boolean;
  locked_until?: string;
  attempts_remaining?: number;
}

export interface CheckPINStatusRequest {
  // No parameters needed, uses authenticated user
}

export interface CheckPINStatusResponse {
  has_pin: boolean;
  pin_set: boolean;
  pin_locked: boolean;
  locked_until?: string;
}

export interface ResetPINRequest {
  user_id: string; // Admin only
  new_pin?: string; // Optional, if not provided, user must set new PIN
}

export interface ResetPINResponse {
  success: boolean;
  message: string;
}

// ============================================================================
// PIN Validation
// ============================================================================

export const PIN_VALIDATION = {
  LENGTH: 4,
  MAX_ATTEMPTS: 5,
  LOCK_DURATION_MINUTES: 30,
  REGEX: /^\d{4}$/, // Exactly 4 digits
} as const;
