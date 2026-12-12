/**
 * Response Rule Engine Type Definitions
 * 
 * Self-learning response classification system
 */

import { Timestamp } from 'firebase-admin/firestore';
import { BillType } from '../constants/billTypes';
import { RuleOutcome, Environment } from '../constants/statuses';
import { ProviderId } from '../constants/providers';

/**
 * Rule matching strategies
 */
export type MatchType = 'contains' | 'equals' | 'regex' | 'json_path';

/**
 * Target field for matching
 * Can be a simple field name or a JSON path (e.g., "data.message")
 */
export type TargetField = 
  | 'full_raw_text'      // Stringify entire response
  | 'status'
  | 'message'
  | 'code'
  | 'response_description'
  | 'transaction_status'
  | 'data.message'
  | 'data.status'
  | 'content.transaction_id'
  | string;              // Allow custom JSON paths

/**
 * Response rule document
 */
export interface ResponseRule {
  ruleId: string;
  providerId: ProviderId;
  billType: BillType | null;     // null = applies to all bill types for this provider
  
  // Matching criteria
  targetField: TargetField;
  matchType: MatchType;
  pattern: string;               // String, regex, or expected value
  caseSensitive: boolean;
  
  // Outcome
  resolvedStatus: RuleOutcome;
  
  // Priority & Control
  priority: number;              // Higher number = evaluated first
  active: boolean;
  
  // Admin metadata
  description: string;
  createdBy: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
  lastMatchedAt: Timestamp | null;
  matchCount: number;
}

/**
 * Response review queue entry
 * 
 * When no rule matches, transaction goes here for admin review
 */
export interface ResponseReviewQueueEntry {
  queueId: string;
  transactionId: string;
  
  // Context
  providerId: ProviderId;
  billType: BillType;
  environment: Environment;
  userId: string;
  amount: number;
  recipient: string;
  
  // Response data
  rawResponse: Record<string, any> | string;
  httpStatus: number;
  
  // Extracted candidates (help admin create rule)
  extractedCandidates: {
    possibleStatusFields: Array<{ field: string; value: any }>;
    possibleMessageFields: Array<{ field: string; value: any }>;
  };
  
  // Admin review
  reviewed: boolean;
  reviewedBy: string | null;
  reviewedAt: Timestamp | null;
  resolvedStatus: RuleOutcome | null;
  adminNotes: string | null;
  
  createdAt: Timestamp;
}

/**
 * Request to create a new response rule
 */
export interface CreateRuleRequest {
  providerId: ProviderId;
  billType: BillType | null;
  targetField: TargetField;
  matchType: MatchType;
  pattern: string;
  caseSensitive: boolean;
  resolvedStatus: RuleOutcome;
  priority: number;
  description: string;
}

/**
 * Request to test a rule against sample response
 */
export interface TestRuleRequest {
  rule: Omit<CreateRuleRequest, 'description'>;
  testResponse: Record<string, any> | string;
}

/**
 * Response from test rule
 */
export interface TestRuleResponse {
  matches: boolean;
  extractedValue: any;
  matchDetails: string;
}

/**
 * Result from rule evaluation
 */
export interface RuleEvaluationResult {
  matched: boolean;
  resolvedStatus: RuleOutcome | null;
  matchedRuleId: string | null;
  needsReview: boolean;
  matchDetails?: string;
}
