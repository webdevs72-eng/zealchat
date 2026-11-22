# Wallet Transaction Visibility Bugfix Design

## Overview

This bugfix addresses inconsistent transaction visibility across different user types in the ZealChat Flutter application. The core issue is that some users (both regular users and merchants) cannot see their wallet transactions while others can, despite having transactions in the system. This manifests in empty transaction lists on wallet screens and inconsistent transaction history displays across customers.

The fix focuses on the transaction fetching logic in the Firestore-based wallet system, examining user permission handling, data filtering patterns, and the collection structure to ensure all users can properly access their transaction history regardless of their role.

## Glossary

- **Bug_Condition (C)**: The condition where users have transactions in Firestore but cannot see them in the UI - wallet screens show empty states despite transaction data existing
- **Property (P)**: The desired behavior where all users can view their complete transaction history with consistent data access patterns
- **Preservation**: Existing wallet balance calculations, transaction creation logic, and role-based merchant balance handling that must remain unchanged
- **WalletService**: The Firebase service class in `lib/features/wallet/services/wallet_service.dart` that handles Firestore queries for wallet and transaction data
- **WalletRepository**: The repository class in `lib/features/wallet/repositories/wallet_repository.dart` that converts Firestore data to domain models
- **WalletProviders**: The Riverpod providers in `lib/features/wallet/providers/wallet_providers.dart` that manage UI state for wallet and transaction data
- **Firestore Collection Structure**: The hierarchical structure `wallets/{userId}/ledger/{transactionId}` used to store transaction data
- **User Role**: The `isMerchant` boolean flag in UserProfile that distinguishes between regular users and merchants
- **Merchant Balance**: The separate balance tracking (`merchant_balance` field) used for merchant users alongside regular balance

## Bug Details

### Bug Condition

The bug manifests when users attempt to view their wallet transaction history but see empty lists despite having actual transaction data stored in Firestore. The transaction fetching logic in `WalletService.fetchTransactions()` may be incorrectly filtering results, using wrong collection paths, or failing to handle user permissions properly.

**Formal Specification:**
```
FUNCTION isBugCondition(input)
  INPUT: input of type { userId: String, userRole: UserRole }
  OUTPUT: boolean
  
  RETURN hasTransactionsInFirestore(input.userId) 
         AND transactionListEmpty(input.userId, input.userRole)
         AND walletExists(input.userId)
         AND userAuthenticated(input.userId)
END FUNCTION
```

### Examples

- **Regular User Example**: User ID "user123" has 5 completed transactions in Firestore collection `wallets/user123/ledger/` but wallet screen shows "No transactions found"
- **Merchant User Example**: Merchant ID "merchant456" has received payments (merchant_balance transactions) but transaction history screen is empty
- **Cross-Customer Inconsistency**: Some users see transactions correctly while others with identical setup and data cannot see any transactions
- **Edge Case**: New users with only pending transactions may not see them if status filtering is incorrect

## Expected Behavior

### Preservation Requirements

**Unchanged Behaviors:**
- Wallet balance calculations must continue to work exactly as before for both regular and merchant balances
- Transaction creation logic through `createLedgerEntry()` must remain unchanged to avoid breaking payment flows
- Merchant-specific balance tracking and order completion flows must be preserved
- User authentication and role-based access patterns for other wallet operations

**Scope:**
All wallet operations that do NOT involve reading/displaying transaction lists should be completely unaffected by this fix. This includes:
- Balance updates and wallet funding operations
- Transaction creation during payments and order processing
- Merchant balance calculations and escrow releases
- Real-time wallet balance streaming and updates

## Hypothesized Root Cause

Based on the bug description and code analysis, the most likely issues are:

1. **Firestore Query Path Issues**: The `fetchTransactions()` method may be using incorrect collection references or document paths
   - Collection path `wallets/{userId}/ledger` might have permission issues
   - User ID parameter might be incorrectly passed or transformed
   - Query might be targeting wrong Firestore database or project

2. **User ID Mismatch**: The user ID used for wallet operations might not match transaction document IDs
   - Authentication provider might return different user ID format than what's stored in transactions
   - Wallet document ID might not align with ledger subcollection user references

3. **Role-Based Filtering Errors**: Transaction filtering might incorrectly exclude valid transactions based on user roles
   - Merchant users might be filtered differently than regular users
   - Transaction types (`entry_type`) might be filtered incorrectly for different user roles

4. **Data Model Inconsistencies**: Timestamp conversion or JSON deserialization might be failing silently
   - `_convertTimestamps()` method in WalletRepository might be breaking transaction parsing
   - Firestore Timestamp to DateTime conversion could be causing query failures

5. **Provider State Management**: Riverpod providers might be caching empty results or not refreshing properly
   - `walletTransactionsProvider` might be using stale wallet references
   - Stream providers might not be reacting to authentication state changes correctly

## Correctness Properties

Property 1: Bug Condition - Transaction Visibility

_For any_ authenticated user with existing transactions in Firestore (`wallets/{userId}/ledger` collection), the fixed transaction fetching logic SHALL successfully retrieve and display all their transactions in the wallet UI, regardless of whether they are a regular user or merchant.

**Validates: Requirements 2.1, 2.2**

Property 2: Preservation - Wallet Operations Integrity

_For any_ wallet operation that is NOT related to reading transaction lists (balance updates, transaction creation, merchant balance calculations), the fixed code SHALL produce exactly the same behavior as the original code, preserving all existing financial calculation logic and data integrity constraints.

**Validates: Requirements 3.1, 3.2, 3.3**

## Fix Implementation

### Changes Required

Assuming our root cause analysis is correct:

**File**: `lib/features/wallet/services/wallet_service.dart`

**Function**: `fetchTransactions()` and `listenToTransactions()`

**Specific Changes**:
1. **Firestore Query Validation**: Add logging and validation to ensure correct collection path construction
   - Validate `userId` parameter is not null/empty before building collection reference
   - Add debug logging to verify the exact Firestore path being queried
   - Ensure consistent user ID format across wallet and ledger operations

2. **Error Handling Enhancement**: Improve error handling to surface permission or path issues
   - Catch and log specific Firestore permission errors vs general exceptions
   - Add fallback queries or retry logic for transient Firestore issues
   - Return empty lists gracefully while logging the specific failure reason

3. **Query Optimization**: Ensure the Firestore query structure matches the actual data model
   - Verify orderBy('created_at') field exists and is indexed properly
   - Check if limit/offset parameters are being applied correctly
   - Validate that the subcollection structure `wallets/{userId}/ledger` is correct

4. **User ID Consistency**: Ensure the userId parameter aligns with Firestore document structure
   - Cross-reference userId with actual wallet document IDs in Firestore
   - Validate that ledger subcollection documents use consistent user references
   - Check if userId needs transformation (e.g., Firebase Auth UID vs custom user ID)

5. **Role-Agnostic Querying**: Ensure transaction fetching doesn't inadvertently filter by user role
   - Remove any implicit merchant/user role filtering in base transaction queries
   - Ensure all transaction types are included regardless of `isMerchant` status
   - Validate that merchant-specific fields don't affect query results for regular users

**File**: `lib/features/wallet/repositories/wallet_repository.dart`

**Function**: `fetchTransactions()` and `_convertTimestamps()`

**Specific Changes**:
1. **Timestamp Conversion Safety**: Add null checks and error handling for timestamp conversion
2. **JSON Parsing Robustness**: Ensure WalletLedger.fromJson() handles missing or malformed data gracefully
3. **Logging Enhancement**: Add detailed logging for each step of the data transformation pipeline

**File**: `lib/features/wallet/providers/wallet_providers.dart`

**Function**: `walletTransactionsAsyncProvider` and `walletTransactionsProvider`

**Specific Changes**:
1. **Provider Dependencies**: Ensure providers correctly wait for wallet data before fetching transactions
2. **Error State Handling**: Improve error handling in stream providers to prevent empty states on errors
3. **Cache Invalidation**: Ensure transaction providers refresh when user authentication changes

## Testing Strategy

### Validation Approach

The testing strategy follows a two-phase approach: first, surface counterexamples that demonstrate the bug on unfixed code, then verify the fix works correctly and preserves existing behavior.

### Exploratory Bug Condition Checking

**Goal**: Surface counterexamples that demonstrate the bug BEFORE implementing the fix. Confirm or refute the root cause analysis. If we refute, we will need to re-hypothesize.

**Test Plan**: Create test scenarios with known transaction data in Firestore, then attempt to fetch transactions using the current implementation. Run these tests on the UNFIXED code to observe failures and understand the root cause.

**Test Cases**:
1. **Regular User Transaction Test**: Create test data for regular user with wallet funding transactions (will fail on unfixed code)
2. **Merchant User Transaction Test**: Create test data for merchant with order payment transactions (will fail on unfixed code)  
3. **Mixed Transaction Types Test**: Create user with both regular and merchant-type transactions (will fail on unfixed code)
4. **New User Edge Case**: Test user with only pending status transactions (may fail on unfixed code)

**Expected Counterexamples**:
- Transaction queries return empty results despite Firestore data existing
- Possible causes: incorrect collection paths, user ID mismatches, permission errors, timestamp parsing failures

### Fix Checking

**Goal**: Verify that for all inputs where the bug condition holds, the fixed function produces the expected behavior.

**Pseudocode:**
```
FOR ALL user WHERE isBugCondition(user) DO
  result := fetchTransactions_fixed(user.userId)
  ASSERT result.length > 0 AND containsExpectedTransactions(result, user.userId)
END FOR
```

### Preservation Checking

**Goal**: Verify that for all inputs where the bug condition does NOT hold, the fixed function produces the same result as the original function.

**Pseudocode:**
```
FOR ALL operation WHERE NOT isTransactionFetching(operation) DO
  ASSERT walletService_original(operation) = walletService_fixed(operation)
END FOR
```

**Testing Approach**: Property-based testing is recommended for preservation checking because:
- It generates many test cases automatically across the input domain
- It catches edge cases that manual unit tests might miss  
- It provides strong guarantees that behavior is unchanged for all non-transaction-fetching operations

**Test Plan**: Observe behavior on UNFIXED code first for wallet balance operations, transaction creation, and merchant flows, then write property-based tests capturing that behavior.

**Test Cases**:
1. **Balance Update Preservation**: Observe that wallet balance updates work correctly on unfixed code, then write test to verify this continues after fix
2. **Transaction Creation Preservation**: Observe that creating new transactions works correctly on unfixed code, then write test to verify this continues after fix  
3. **Merchant Flow Preservation**: Observe that merchant order completion and escrow release work correctly on unfixed code, then write test to verify this continues after fix
4. **Provider State Preservation**: Observe that wallet balance streaming and real-time updates work correctly on unfixed code, then write test to verify this continues after fix

### Unit Tests

- Test transaction fetching with various user IDs and roles (regular vs merchant users)
- Test edge cases (empty collections, malformed data, permission errors)
- Test that Firestore query paths are constructed correctly for different user types
- Test timestamp conversion and JSON parsing error handling

### Property-Based Tests

- Generate random user IDs and verify transaction fetching works correctly for users with existing data
- Generate random transaction data structures and verify preservation of non-fetching wallet operations
- Test that all wallet balance operations continue to work across many user scenarios and transaction types

### Integration Tests

- Test full wallet screen flow with transaction fetching for both user types
- Test switching between users and verify transaction lists update correctly
- Test that transaction creation flows continue to work and new transactions appear in lists immediately
- Test real-time transaction streaming and UI updates work correctly after fixes