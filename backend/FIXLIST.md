# Callable Functions to Fix

## Pattern
For each file:
1. Remove `import * as functions from 'firebase-functions'`
2. Add `import { CallableContext, HttpsError } from '../types/callable.types'`
3. Change `functions.https.onCall(async (data, context) => { ... })` to `async (data: Type, context: CallableContext): Promise<ReturnType> => { ... }`
4. Change `functions.https.HttpsError` to `HttpsError`
5. Change `functions.logger.error/info/log` to `console.error/info/log`
6. Keep ALL business logic exactly as is

## ZealPoints (7 files)
- [x] getZealPointBalance.ts
- [x] getZealPointTransactions.ts
- [ ] getZealPointStats.ts
- [ ] calculateZealPointDiscount.ts
- [ ] giftZealPoints.ts
- [ ] revokeZealPoints.ts
- [ ] updateZealPointSettings.ts

## PIN (5 files)
- [ ] setPIN.ts
- [ ] verifyPIN.ts
- [ ] changePIN.ts
- [ ] resetPIN.ts
- [ ] checkPINStatus.ts

## Transfer (3 files)
- [ ] initiateTransfer.ts
- [ ] resolveAccountNumber.ts
- [ ] listBanks.ts

## Wallet (2 files)
- [ ] chatTransfer.ts
- [ ] merchantWithdrawToWallet.ts

## Admin (14 files)
- Need to list all from backend/src/admin/

## Customer (5 files)
- Need to list all from backend/src/customer/

## Notifications (1 callable)
- [ ] sendAnnouncement.ts

## Calls (1 callable)
- [ ] createDyteMeeting.ts

## Checkout (1 callable)
- [ ] generateCheckoutLink.ts

## Bill Payments (15 callables)
- Need to list all from backend/src/billPayment/

Total: ~54 callable functions to fix
