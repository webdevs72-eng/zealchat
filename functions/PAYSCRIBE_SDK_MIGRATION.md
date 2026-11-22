# Payscribe SDK Migration Plan

## Overview
Migrate from custom HTTP requests to official `@payscribe/sdk` for improved security, type safety, and maintainability.

## SDK Capabilities

### ✅ Available in SDK
1. **Virtual Accounts**
   - Static/dynamic creation
   - Lookup, activate, deactivate
   - Payment confirmation
   - Sandbox simulation

2. **Virtual Cards** (USD)
   - Card issuance & management
   - Stablecoin funding
   - Transaction history

3. **Bills Payments**
   - Cable, Data, Electricity
   - Airtime, Betting, International
   - E-pins, SMS

4. **Webhooks**
   - Signature verification
   - Event parsing

5. **Hosted Checkout**
   - Session management

### ❌ Not in SDK (Keep Custom)
- Customer creation (tier 0)
- Customer tier upgrades
- Customer details lookup
- These stay in `payscribeClient.ts`

## Migration Strategy

### Phase 1: Core Infrastructure ✅ DONE
- [x] Install `@payscribe/sdk`
- [x] Create SDK wrapper in `helpers/payscribeSDK.ts`
- [x] Update virtual account creation

### Phase 2: Virtual Accounts (IN PROGRESS)
- [x] Replace manual HTTP in `upgradePayscribeToTier1.ts`
- [ ] Update `syncVirtualAccount.ts` to use SDK
- [ ] Update webhook to use SDK verification
- [ ] Add payment confirmation via SDK

### Phase 3: Bills Payments
- [ ] Refactor `purchaseAirtime.ts` to use SDK
- [ ] Refactor `purchaseData.ts` to use SDK
- [ ] Add cable TV payments via SDK
- [ ] Add electricity payments via SDK
- [ ] Add betting wallet funding via SDK

### Phase 4: Webhooks
- [ ] Use SDK signature verification
- [ ] Use SDK event parsing
- [ ] Remove manual signature checking

### Phase 5: Testing & Validation
- [ ] Test virtual account creation
- [ ] Test payment confirmation
- [ ] Test bills payments
- [ ] Verify webhook signatures

## File Changes Required

### New Files
- `functions/src/helpers/payscribeSDK.ts` - SDK wrapper/initializer

### Files to Update
1. `upgradePayscribeToTier1.ts` - ✅ Use SDK for virtual accounts
2. `syncVirtualAccount.ts` - Use SDK
3. `payscribeVirtualAccountWebhook.ts` - Use SDK verification
4. `purchaseAirtime.ts` - Use SDK
5. `purchaseData.ts` - Use SDK

### Files to Keep (No SDK alternative)
- `payscribeClient.ts` - Customer management functions
- `payscribe.config.ts` - Configuration loader

## SDK Authentication

**Critical**: SDK uses `secretKey` parameter (not public key like our REST API).

```typescript
const payscribe = new Payscribe({
  secretKey: process.env.PAYSCRIBE_SECRET_KEY!,
  environment: "production" // or "sandbox"
});
```

## Security Benefits

1. **No manual HTTP construction** - Reduces injection risks
2. **Built-in signature verification** - Proper webhook security
3. **TypeScript types** - Compile-time safety
4. **Official support** - Updates from Payscribe team
5. **Error handling** - `PayscribeApiError` with structured responses

## Breaking Changes

### Before (Custom HTTP)
```typescript
const response = await axios.post(
  `${baseUrl}/virtual-accounts/create/static`,
  body,
  { headers: { Authorization: `Bearer ${publicKey}` } }
);
```

### After (SDK)
```typescript
const account = await payscribe.virtualAccounts.createStatic({
  customerId: "uuid",
  banks: ["palmpay"],
  currency: "NGN",
  identity: { type: "bvn", number: "123" }
});
```

## Next Actions

1. Create `payscribeSDK.ts` wrapper
2. Update remaining virtual account functions
3. Refactor bills payment functions
4. Add comprehensive error handling
5. Update webhook verification
6. Add integration tests
