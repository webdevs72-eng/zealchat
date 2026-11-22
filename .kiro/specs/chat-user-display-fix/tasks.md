# Implementation Plan

## Overview

This task list implements the chat system user display bugfix using the bug condition methodology. The fix addresses critical display issues where users see generic placeholder text ("user", "username") instead of actual user names in chat interfaces.

## Implementation Tasks

- [-] 1. Write bug condition exploration test
  - **Property 1: Bug Condition** - Chat System Displays Placeholder Names Instead of Real Names
  - **CRITICAL**: This test MUST FAIL on unfixed code - failure confirms the bug exists
  - **DO NOT attempt to fix the test or the code when it fails**
  - **NOTE**: This test encodes the expected behavior - it will validate the fix when it passes after implementation
  - **GOAL**: Surface counterexamples that demonstrate the bug exists
  - **Scoped PBT Approach**: For deterministic bugs, scope the property to the concrete failing case(s) to ensure reproducibility
  - Test that chat system displays placeholder names (isBugCondition: displayedName IN ['user', 'User', 'Unknown'] OR displayedUsername STARTS_WITH 'user_') for valid users
  - Create test scenarios: new user registration → profile creation → chat display pipeline
  - Test conversation list display, message sender names, and user selection screens
  - The test assertions should match the Expected Behavior Properties from design (real names should be displayed)
  - Run test on UNFIXED code
  - **EXPECTED OUTCOME**: Test FAILS (this is correct - it proves the bug exists)
  - Document counterexamples found to understand root cause (e.g., "User John Smith appears as 'User' in conversation list", "Username johnsmith123 appears as 'user_abc123def456'")
  - Mark task complete when test is written, run, and failure is documented
  - _Requirements: 1.1, 1.2, 1.3, 1.4_

- [~] 2. Write preservation property tests (BEFORE implementing fix)
  - **Property 2: Preservation** - Chat Functionality Behavior Preservation
  - **IMPORTANT**: Follow observation-first methodology
  - Observe behavior on UNFIXED code for non-display-related chat functionality
  - Test message sending, conversation creation, real-time updates, typing indicators
  - Test authentication integration, navigation, and media sharing functionality
  - Write property-based tests capturing observed behavior patterns from Preservation Requirements
  - Property-based testing generates many test cases for stronger guarantees
  - Run tests on UNFIXED code
  - **EXPECTED OUTCOME**: Tests PASS (this confirms baseline behavior to preserve)
  - Mark task complete when tests are written, run, and passing on unfixed code
  - _Requirements: 3.1, 3.2, 3.3, 3.4_

- [ ] 3. Fix ProfileService default creation logic to avoid placeholder names

  - [~] 3.1 Modify createProfileIfNotExists method in ProfileService
    - Update profile creation to require username and fullName parameters instead of using defaults
    - Change `'username': username ?? 'user_$userId'` to validate username parameter is provided
    - Change `'full_name': fullName ?? 'User'` to validate fullName parameter is provided
    - Add input validation to ensure real data is provided during profile creation
    - Prevent creation of profiles with placeholder values like 'User' or 'user_[uid]'
    - _Bug_Condition: isBugCondition(input) where input.displayedName IN ['user', 'User', 'Unknown'] OR input.displayedUsername STARTS_WITH 'user_'_
    - _Expected_Behavior: expectedBehavior(result) from design - real names and usernames displayed_
    - _Preservation: Preserve all existing chat functionality including message sending, conversation creation, and real-time updates_
    - _Requirements: 2.1, 2.2_

  - [~] 3.2 Add profile repair logic for existing placeholder profiles
    - Create method to detect profiles with placeholder data patterns
    - Scan for profiles with names matching ['User', 'user', 'Unknown'] or usernames starting with 'user_'
    - Attempt to retrieve real names from users collection or Firebase Auth displayName
    - Update detected placeholder profiles with correct user information
    - Add logging for profile repair operations and success/failure tracking
    - _Requirements: 2.1, 2.2_

- [ ] 4. Enhance error handling in ChatRepository and ChatService

  - [~] 4.1 Improve ChatRepository._populateConversation error handling
    - Add robust fallback logic when ChatService.fetchProfile returns null
    - If profile is null, attempt to create/repair the profile with real user data
    - Add meaningful error logging for profile lookup failures
    - Replace "Unknown" display with profile repair attempts or meaningful error messages
    - Cache valid profiles to avoid repeated failed lookups
    - _Requirements: 2.1, 2.2, 2.3_

  - [~] 4.2 Enhance ChatService.fetchProfile reliability
    - Improve error handling for missing profiles (return meaningful error info instead of null)
    - Add retry logic for transient Firestore connection failures
    - Implement profile existence verification before attempting fetch
    - Add logging for profile fetch operations and failure patterns
    - _Requirements: 2.4_

- [ ] 5. Add profile data validation to detect and fix placeholder values

  - [~] 5.1 Implement profile validation in ChatRepository
    - Add validation to detect placeholder names in fetched profiles
    - Check if profile.full_name matches placeholder patterns ['User', 'user', 'Unknown']
    - Check if profile.username starts with 'user_' pattern
    - Trigger profile repair process automatically when placeholders detected
    - _Requirements: 2.1, 2.2_

  - [~] 5.2 Integrate profile validation with conversation population
    - Call profile validation during conversation and message population
    - Ensure repaired profiles are used immediately for display
    - Update conversation cache with corrected profile data
    - _Requirements: 2.3, 2.4_

- [ ] 6. Test end-to-end flow: registration → profile creation → chat display

  - [~] 6.1 Verify bug condition exploration test now passes
    - **Property 1: Expected Behavior** - Chat System Displays Real Names Instead of Placeholders
    - **IMPORTANT**: Re-run the SAME test from task 1 - do NOT write a new test
    - The test from task 1 encodes the expected behavior
    - When this test passes, it confirms the expected behavior is satisfied
    - Run bug condition exploration test from step 1
    - **EXPECTED OUTCOME**: Test PASSES (confirms bug is fixed)
    - _Requirements: Expected Behavior Properties from design - 2.1, 2.2, 2.3, 2.4_

  - [~] 6.2 Verify preservation tests still pass
    - **Property 2: Preservation** - Chat Functionality Behavior Preservation
    - **IMPORTANT**: Re-run the SAME tests from task 2 - do NOT write new tests
    - Run preservation property tests from step 2
    - **EXPECTED OUTCOME**: Tests PASS (confirms no regressions)
    - Confirm all non-display chat functionality still works correctly
    - _Requirements: 3.1, 3.2, 3.3, 3.4_

  - [~] 6.3 Test complete registration to chat display pipeline
    - Test new user registration with real name and username
    - Verify profile creation uses provided registration data (not placeholders)
    - Verify chat interface displays actual names in conversation lists and message displays
    - Test that existing users with placeholder profiles get automatically repaired
    - _Requirements: 2.1, 2.2, 2.3, 2.4_

- [~] 7. Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.
  - Verify chat system displays real user names consistently across all interfaces
  - Verify no regressions in existing chat functionality
  - Document any remaining issues or edge cases discovered during testing