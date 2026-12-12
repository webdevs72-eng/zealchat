/**
 * Rule Evaluator Module
 * 
 * Evaluates provider responses against response rules
 */

import * as admin from 'firebase-admin';
import { ProviderId } from '../../constants/providers';
import { BillType } from '../../constants/billTypes';
import { RuleOutcome } from '../../constants/statuses';
import { COLLECTIONS } from '../../constants/collections';
import { ResponseRule, RuleEvaluationResult } from '../../types/responseRule.types';
import { extractValueByPath, matchesPattern, normalizeResponse } from './responseParser';

/**
 * Evaluate response against all matching rules
 * 
 * @param providerId - Provider ID
 * @param billType - Bill type
 * @param rawResponse - Raw provider response
 * @returns Evaluation result
 */
export async function evaluateResponse(
  providerId: ProviderId,
  billType: BillType,
  rawResponse: any
): Promise<RuleEvaluationResult> {
  try {
    // Normalize response
    const response = normalizeResponse(rawResponse);
    
    // Fetch matching rules (sorted by priority DESC)
    const rules = await fetchMatchingRules(providerId, billType);
    
    if (rules.length === 0) {
      console.warn(`No response rules found for ${providerId} + ${billType}`);
      return {
        matched: false,
        resolvedStatus: null,
        matchedRuleId: null,
        needsReview: true,
        matchDetails: 'No matching rules configured',
      };
    }
    
    // Evaluate each rule in priority order
    for (const rule of rules) {
      const matchResult = evaluateRule(rule, response);
      
      if (matchResult.matches) {
        // Update rule statistics
        await updateRuleStats(rule.ruleId);
        
        return {
          matched: true,
          resolvedStatus: rule.resolvedStatus,
          matchedRuleId: rule.ruleId,
          needsReview: false,
          matchDetails: matchResult.details,
        };
      }
    }
    
    // No rule matched - needs review
    console.warn(`No rule matched for ${providerId} + ${billType}`, {
      response: JSON.stringify(response).substring(0, 200),
    });
    
    return {
      matched: false,
      resolvedStatus: null,
      matchedRuleId: null,
      needsReview: true,
      matchDetails: 'No rule matched - response sent for admin review',
    };
  } catch (error) {
    console.error('Evaluate response error:', error);
    return {
      matched: false,
      resolvedStatus: null,
      matchedRuleId: null,
      needsReview: true,
      matchDetails: 'Evaluation error - needs review',
    };
  }
}

/**
 * Fetch rules matching provider and bill type
 * 
 * @param providerId - Provider ID
 * @param billType - Bill type
 * @returns List of rules sorted by priority
 */
async function fetchMatchingRules(
  providerId: ProviderId,
  billType: BillType
): Promise<ResponseRule[]> {
  const db = admin.firestore();
  
  // Query for rules matching this provider
  // Rules with billType=null apply to all bill types
  const snapshot = await db
    .collection(COLLECTIONS.RESPONSE_RULES)
    .where('providerId', '==', providerId)
    .where('active', '==', true)
    .orderBy('priority', 'desc')
    .get();
  
  const rules: ResponseRule[] = [];
  
  snapshot.docs.forEach(doc => {
    const rule = doc.data() as ResponseRule;
    
    // Include rule if:
    // 1. billType is null (applies to all)
    // 2. billType matches exactly
    if (rule.billType === null || rule.billType === billType) {
      rules.push({ ...rule, ruleId: doc.id });
    }
  });
  
  return rules;
}

/**
 * Evaluate a single rule against response
 * 
 * @param rule - Response rule
 * @param response - Normalized response
 * @returns Match result
 */
function evaluateRule(
  rule: ResponseRule,
  response: Record<string, any>
): { matches: boolean; details: string } {
  try {
    // Extract value from response
    const extractedValue = extractValueByPath(response, rule.targetField);
    
    if (extractedValue === null || extractedValue === undefined) {
      return {
        matches: false,
        details: `Field '${rule.targetField}' not found in response`,
      };
    }
    
    // Check if value matches pattern
    const matches = matchesPattern(
      extractedValue,
      rule.pattern,
      rule.matchType,
      rule.caseSensitive
    );
    
    if (matches) {
      return {
        matches: true,
        details: `Matched rule ${rule.ruleId}: ${rule.targetField} ${rule.matchType} "${rule.pattern}" → ${rule.resolvedStatus}`,
      };
    }
    
    return {
      matches: false,
      details: `Value did not match: got "${extractedValue}", expected ${rule.matchType} "${rule.pattern}"`,
    };
  } catch (error) {
    console.error('Evaluate rule error:', error);
    return {
      matches: false,
      details: `Error evaluating rule: ${error}`,
    };
  }
}

/**
 * Update rule match statistics
 * 
 * @param ruleId - Rule ID
 */
async function updateRuleStats(ruleId: string): Promise<void> {
  try {
    await admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_RULES)
      .doc(ruleId)
      .update({
        lastMatchedAt: admin.firestore.FieldValue.serverTimestamp(),
        matchCount: admin.firestore.FieldValue.increment(1),
      });
  } catch (error) {
    console.error('Update rule stats error:', error);
    // Don't throw - statistics update failure shouldn't block transaction
  }
}

/**
 * Test a rule against sample response (for admin rule creation)
 * 
 * @param rule - Rule to test
 * @param testResponse - Sample response
 * @returns Test result
 */
export function testRule(
  rule: Omit<ResponseRule, 'ruleId' | 'createdBy' | 'createdAt' | 'updatedAt' | 'lastMatchedAt' | 'matchCount' | 'priority' | 'active' | 'description'>,
  testResponse: any
): { matches: boolean; extractedValue: any; details: string } {
  const response = normalizeResponse(testResponse);
  const extractedValue = extractValueByPath(response, rule.targetField);
  
  if (extractedValue === null || extractedValue === undefined) {
    return {
      matches: false,
      extractedValue: null,
      details: `Field '${rule.targetField}' not found in response`,
    };
  }
  
  const matches = matchesPattern(
    extractedValue,
    rule.pattern,
    rule.matchType,
    rule.caseSensitive
  );
  
  return {
    matches,
    extractedValue,
    details: matches
      ? `✅ Match: ${rule.targetField}="${extractedValue}" ${rule.matchType} "${rule.pattern}"`
      : `❌ No match: ${rule.targetField}="${extractedValue}" does not ${rule.matchType} "${rule.pattern}"`,
  };
}
