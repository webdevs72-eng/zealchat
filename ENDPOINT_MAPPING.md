# Flutter → Backend API Endpoint Mapping

This document lists ALL API calls Flutter makes and their corresponding backend routes.

## ✅ = Route exists | ❌ = Missing | 🔧 = Needs alias

---

## ZealPoints (`/api/v1/zealpoints`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `zealpoints/getBalance` | `/getBalance` | ❌ | Add route |
| `zealpoints/getTransactions` | `/transactions` | ❌ | Add route |
| `zealpoints/calculateDiscount` | - | ❌ | Add route |
| `zealpoints/gift` | - | ❌ | Add route |
| `zealpoints/revoke` | - | ❌ | Add route |
| `zealpoints/getStats` | - | ❌ | Add route |
| `zealpoints/updateSettings` | - | ❌ | Add route |

---

## Wallet/Checkout (`/api/v1/wallet` or `/api/v1/checkout`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `wallet/generatePaymentLink` | - | ❌ | Add route |

---

## Transfers (`/api/v1/transfers`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `transfers/listBanks` | `/listBanks` | ✅ | Already exists |
| `transfers/resolveAccount` | `/resolveAccount` | ✅ | Already exists |
| `transfers/initiate` | `/initiateTransfer` | 🔧 | Add alias `/initiate` |

---

## PIN (`/api/v1/pin`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `pin/checkStatus` | `/status` | ✅ | Just added alias |
| `pin/set` | `/set` | ✅ | Already exists |
| `pin/change` | `/change` | ✅ | Already exists |
| `pin/verify` | `/verify` | ✅ | Already exists |

---

## Payscribe Customer (`/api/v1/payscribe`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `payscribe/createCustomer` | `/createCustomer` | ✅ | Already exists |
| `payscribe/upgradeTier1` | - | ❌ | Add route |

---

## Calls (`/api/v1/calls`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `calls/create` | `/create` | ✅ | Just added |
| `calls/join` | `/join` | ✅ | Just added |
| `calls/end` | `/end` | ✅ | Just added |
| `calls/reject` | `/reject` | ✅ | Just added |

---

## Bills (`/api/v1/bills`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `bills/processBillPaymentV2` | - | ❌ | Add route |
| `bills/validateBillRecipient` | - | ❌ | Add route |
| `bills/purchaseAirtime` | `/purchaseAirtime` | ✅ | Already exists |
| `bills/getBillCategories` | - | ❌ | Add route |
| `bills/getBillProducts` | - | ❌ | Add route |
| `bills/getBillProductById` | - | ❌ | Add route |
| `bills/syncBillCategoriesManual` | - | ❌ | Add route |
| `bills/validateBillCustomer` | - | ❌ | Add route |
| `bills/purchaseData` | `/purchaseData` | ✅ | Already exists |
| `bills/purchaseCableTV` | `/payCableTv` | 🔧 | Add alias `/purchaseCableTV` |
| `bills/purchaseElectricity` | `/payElectricity` | 🔧 | Add alias `/purchaseElectricity` |
| `bills/getWalletBalance` | - | ❌ | Add route (or redirect to wallet) |

---

## Admin (`/api/v1/admin`)

| Flutter Call | Backend Route | Status | Action Needed |
|--------------|---------------|--------|---------------|
| `admin/updateStroWalletConfig` | `/updateStroWalletConfig` | ✅ | Just added |
| `admin/getTransactionReports` | `/getTransactionReports` | ✅ | Just added |
| `admin/checkStroWalletBalance` | `/checkStroWalletBalance` | ✅ | Just added |
| `admin/getDashboardStats` | `/getDashboardStats` | ✅ | Just added |
| `admin/checkVTUNaijaBalance` | `/checkVTUNaijaBalance` | ✅ | Just added |
| `admin/backfillDepositFees` | `/backfillDepositFees` | ✅ | Just added |
| `admin/sendAnnouncement` | `/sendAnnouncement` | ✅ | Just added |

---

## Summary

**Total Endpoints:** 45  
**Already Working:** 20 ✅  
**Need Aliases:** 3 🔧  
**Need New Routes:** 22 ❌

---

## Priority Fixes

### High Priority (Core Features)
1. `bills/purchaseCableTV` → Add alias `/purchaseCableTV`
2. `bills/purchaseElectricity` → Add alias `/purchaseElectricity`
3. `transfers/initiate` → Add alias `/initiate`
4. `zealpoints/getBalance` → Add route
5. `wallet/generatePaymentLink` → Add route

### Medium Priority (Admin/Management)
6. `zealpoints/getTransactions` → Add route
7. `bills/validateBillCustomer` → Add route
8. `bills/getBillCategories` → Add route
9. `bills/getBillProducts` → Add route

### Low Priority (Advanced Features)
10. `zealpoints/calculateDiscount` → Add route
11. `zealpoints/gift` → Add route
12. `zealpoints/revoke` → Add route
13. `payscribe/upgradeTier1` → Add route

---

## Next Steps

1. Add quick aliases for cable TV, electricity, and transfers
2. Check which zealpoints/bills functions exist in backend
3. Add missing routes systematically
