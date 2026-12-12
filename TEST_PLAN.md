# Bill Payment System Test Plan

## Test Environment Setup

### Prerequisites
- Firebase project configured
- Firestore emulator running (optional for local testing)
- Firebase secrets configured (sandbox credentials)
- Test user accounts created

### Test Data Setup

```bash
# 1. Create test user
# - Email: test@zealchat.com
# - Password: Test123456!
# - Wallet balance: ₦10,000
# - ZealPoints: 1000 points
# - PIN: 1234

# 2. Initialize Firestore collections
cd functions/src/scripts
npm run init

# 3. Configure sandbox credentials
firebase functions:secrets:set VTUNG_SANDBOX_USERNAME
firebase functions:secrets:set VTUNG_SANDBOX_PASSWORD
firebase functions:secrets:set PAYSCRIBE_SANDBOX_API_KEY
firebase functions:secrets:set PAYSCRIBE_SANDBOX_SECRET_KEY
```

---

## Unit Tests

### Security Layer
- [ ] Auth verification (valid/invalid tokens)
- [ ] PIN verification (correct/incorrect, lockout after 3 attempts)
- [ ] Wallet freeze check (frozen/active wallets)
- [ ] Idempotency check (duplicate/unique keys)

### Wallet Service
- [ ] Debit wallet (sufficient/insufficient balance)
- [ ] Credit wallet (new/existing wallet)
- [ ] Refund wallet (restore after failure)
- [ ] Profit calculation (all bill types)

### ZealPoints Service
- [ ] Award points (calculation correct)
- [ ] Redeem points (min 100, max 50% of bill)
- [ ] Refund points (restore after failure)
- [ ] Discount calculation (1 point = ₦0.10)

### Response Engine
- [ ] Rule matching (contains, equals, regex)
- [ ] JSON path extraction (nested fields)
- [ ] Candidate field extraction (auto-detect)
- [ ] Priority ordering (highest first)

---

## Integration Tests

### Happy Path: Successful Transaction

**Test Case:** Airtime Purchase ₦1000

```
1. User: test@zealchat.com
2. Wallet: ₦10,000
3. Points: 1000 (redeem 500)
4. Bill: Airtime ₦1000 to 08012345678
5. PIN: 1234

Expected Result:
✅ Security checks pass
✅ Wallet debited: ₦975 (1000 - 50 discount + 25 profit)
✅ Points redeemed: 500
✅ Provider success (VTU.ng sandbox)
✅ Rule matched: code == "000" → SUCCESS
✅ Points awarded: 50 (1000 × 0.05)
✅ Final wallet: ₦9,025
✅ Final points: 550 (1000 - 500 + 50)
```

**Manual Test Steps:**
1. Open Flutter app
2. Navigate to Bill Payments → Airtime
3. Enter phone: 08012345678
4. Enter amount: 1000
5. Set points slider: 500 points
6. Enter PIN: 1234
7. Tap "Pay Now"
8. Verify success screen
9. Check wallet balance: ₦9,025
10. Check points balance: 550

---

### Error Scenarios

#### Test 1: Insufficient Balance

```
Wallet: ₦500
Bill: ₦1000

Expected Result:
❌ "Insufficient balance. Required: ₦1025.00"
✅ No wallet debit
✅ No transaction created
```

#### Test 2: Invalid PIN

```
PIN Attempts: 1234, 5678, 9999

Expected Result:
❌ "Incorrect PIN. 2 attempt(s) remaining"
❌ "Incorrect PIN. 1 attempt(s) remaining"
❌ "Too many failed attempts. Account locked for 15 minutes"
✅ No wallet debit
```

#### Test 3: Duplicate Request

```
Submit same idempotency key twice

Expected Result:
❌ "Duplicate request detected"
✅ Returns existing transaction ID
✅ No double charge
```

#### Test 4: Frozen Wallet

```
Admin freezes wallet
User attempts payment

Expected Result:
❌ "Wallet frozen by admin. Contact support"
✅ No wallet debit
```

#### Test 5: Provider Timeout

```
Provider takes >60 seconds

Expected Result:
✅ Transaction created: PENDING
✅ Wallet debited
❌ Provider timeout error
✅ Automatic refund initiated
✅ Final status: FAILED
```

#### Test 6: Unknown Response

```
Provider returns unexpected response:
{
  "status": "PROCESSING",
  "reference": "ABC123"
}

Expected Result:
✅ Transaction created: PENDING
✅ Wallet debited
✅ Added to review queue
✅ needsReview: true
⏳ User message: "Transaction is being reviewed"
```

---

## Provider Testing

### VTU.ng Sandbox

**Test Accounts:**
- Use VTU.ng sandbox credentials
- Test phone: 08012345678 (sandbox number)
- Test meter: 1234567890 (sandbox meter)

**Test Cases:**
- [ ] Airtime purchase ₦100
- [ ] Data bundle purchase (MTN 1GB)
- [ ] Electricity payment ₦1000 (IKEDC prepaid)
- [ ] Cable TV subscription (DStv Compact)
- [ ] Recharge card printing (5 cards × ₦100)

**Expected Sandbox Responses:**
```json
// Success
{
  "code": "000",
  "response_description": "Transaction successful",
  "data": {
    "transaction_id": "VTUNG_123456"
  }
}

// Failure
{
  "code": "105",
  "response_description": "Insufficient balance",
  "data": null
}

// Pending
{
  "code": "pending",
  "response_description": "Transaction is being processed",
  "data": {
    "transaction_id": "VTUNG_789012"
  }
}
```

### Payscribe Sandbox

**Test Cases:**
- [ ] Airtime purchase ₦100
- [ ] Data bundle purchase
- [ ] Electricity payment
- [ ] Cable TV subscription

---

## Response Rule Testing

### Test Rule Creation

**Scenario:** VTU.ng returns new response

```json
{
  "status": "AWAITING_CONFIRMATION",
  "message": "Please wait while we confirm",
  "ref": "VTU_XYZ"
}
```

**Steps:**
1. Transaction added to review queue
2. Admin opens review queue
3. See extracted candidates:
   - possibleStatusFields: [{ field: "status", value: "AWAITING_CONFIRMATION" }]
   - possibleMessageFields: [{ field: "message", value: "Please wait..." }]
4. Admin clicks "Create Response Rule"
5. Fill form:
   - Target Field: status
   - Match Type: contains
   - Pattern: AWAITING
   - Resolved Status: pending
   - Priority: 85
6. Test rule (shows ✅ Match)
7. Save rule
8. Future similar responses → Auto-classified as PENDING

---

## Admin Dashboard Testing

### Review Queue

- [ ] View pending reviews
- [ ] View reviewed entries
- [ ] Filter by provider
- [ ] Mark as success/failed
- [ ] Add admin notes
- [ ] Create rule from review
- [ ] View statistics

### Response Rules

- [ ] List all rules
- [ ] Filter by provider/bill type
- [ ] Edit existing rule
- [ ] Deactivate rule
- [ ] Test rule against sample response
- [ ] View rule match statistics

---

## Performance Testing

### Load Test Parameters

```
Users: 100 concurrent
Duration: 5 minutes
Transaction types: Mixed (airtime, data, power)
Expected throughput: 20 TPS (transactions per second)
```

### Metrics to Monitor

- Average response time (< 4 seconds)
- P95 response time (< 6 seconds)
- Error rate (< 1%)
- Provider timeout rate (< 5%)
- Database write latency
- Cloud Function cold starts

---

## Security Testing

### Authentication
- [ ] Reject requests without token
- [ ] Reject expired tokens
- [ ] Reject revoked tokens
- [ ] Reject token for different user

### Authorization
- [ ] User can only access own transactions
- [ ] Admin can access all transactions
- [ ] User cannot modify frozen wallet status
- [ ] User cannot modify profit configs

### Injection Testing
- [ ] SQL injection in recipient field
- [ ] XSS in metadata fields
- [ ] Command injection in amount field

---

## Regression Testing

After each deployment, run:

1. **Smoke Test (5 minutes)**
   - One successful airtime transaction
   - Check wallet deduction
   - Check points award

2. **Sanity Test (15 minutes)**
   - All bill types (1 each)
   - One failure scenario
   - One review queue entry

3. **Full Regression (1 hour)**
   - All test cases above
   - All provider integrations
   - All error scenarios

---

## Test Checklist

### Before Production Deployment

- [ ] All unit tests pass
- [ ] All integration tests pass
- [ ] Provider sandbox tests successful
- [ ] Security tests pass
- [ ] Performance benchmarks met
- [ ] Admin dashboard functional
- [ ] Flutter app tested on Android & iOS
- [ ] Firestore indexes deployed
- [ ] Firebase secrets configured (live)
- [ ] Monitoring/alerts configured
- [ ] Rollback plan prepared
- [ ] Support team trained

### Post-Deployment Verification

- [ ] Submit real ₦50 airtime transaction
- [ ] Verify provider charges correctly
- [ ] Verify wallet deducted correctly
- [ ] Verify points awarded correctly
- [ ] Check Firebase logs for errors
- [ ] Monitor for first 24 hours

---

## Bug Tracking

Use this template for bugs:

```
Title: [Component] Short description

Severity: Critical / High / Medium / Low

Steps to Reproduce:
1. 
2. 
3. 

Expected Result:
...

Actual Result:
...

Logs/Screenshots:
...

Environment:
- Platform: Android/iOS/Web
- App Version: 
- User ID: 
- Transaction ID: 
```

---

## Test Automation

### Recommended Tools

- **Backend:** Mocha + Chai (TypeScript)
- **Flutter:** flutter_test + mockito
- **E2E:** Flutter integration tests
- **Load Testing:** Apache JMeter or k6

### CI/CD Pipeline

```yaml
# .github/workflows/test.yml
name: Test Bill Payment System

on: [push, pull_request]

jobs:
  backend-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Run backend tests
        run: |
          cd functions
          npm install
          npm test

  flutter-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: subosito/flutter-action@v2
      - name: Run Flutter tests
        run: flutter test
```

---

## Success Criteria

### Functional
- ✅ All test cases pass
- ✅ Zero critical bugs
- ✅ All bill types working
- ✅ Both providers functional

### Performance
- ✅ < 4 second average response time
- ✅ < 1% error rate
- ✅ Handles 100 concurrent users

### User Experience
- ✅ Intuitive UI
- ✅ Clear error messages
- ✅ Smooth payment flow
- ✅ Responsive on all devices

### Business
- ✅ Accurate profit calculation
- ✅ ZealPoints correctly managed
- ✅ Complete audit trail
- ✅ Admin can resolve issues
