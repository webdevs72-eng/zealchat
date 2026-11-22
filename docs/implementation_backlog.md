
# ZealChat Implementation Backlog

**Status:** Waiting for Volumes 2 (System Architecture) and 3 (Database Design) to begin implementation

---

## Priority 1: Core Architecture &amp; Migration (Prerequisite for all other work)
- Replace Provider with Riverpod (state management)
- Replace Navigator with GoRouter (navigation)
- Remove Firebase and migrate to Supabase only
- Implement repository layer
- Refactor models for Supabase compatibility
- Refactor services for Supabase compatibility

---

## Priority 2: Core Platform Modules
- Authentication (Supabase Auth: email/phone)
- User Profiles
- Wallet (funding via Monnify, wallet‑centric transactions)
- Merchant Balance (separate from customer wallet)
- Chat (text, media, reactions, replies, forwards, typing indicators, read receipts, voice calls)
- Groups (create, invite, manage, admin permissions)
- Status (text, images, videos, 24h expiry)

---

## Priority 3: Marketplace &amp; Commerce
- Marketplace (system announcements, sponsored/featured/trending/recommended/newest/recently viewed merchants, featured products)
- Merchant Stores (business info, badges, hours, vacation mode, delivery, ratings, reviews, unique link)
- Products (physical/digital management, inventory)
- Orders (single‑merchant checkout, lifecycle stages, escrow payments)

---

## Priority 4: Features
- Bill Payments (VTpass integration, wallet‑only payments)
- Referral System (referral rewards, marketplace coupons)
- Coupon System (marketplace/bill coupons, admin‑defined rules)
- Global Search (merchants, products, users, chats, groups)
- Reviews (verified purchasers only)
- Wishlist &amp; Following
- Saved Addresses
- Dispute Resolution
- Notifications (in‑app, email)
- System Announcements
- Merchant Verification (lifecycle)
- Merchant Dashboard
- Admin Panel
- Settings
- Analytics

---

## Priority 5: Deferred (Future Releases)
- Push notifications
- Video calling
- Wallet‑to‑wallet transfers
- Merchant business agents
- AI‑powered assistance
- Loyalty rewards
- Advanced analytics
- Additional digital services

---

## Discrepancies from Current Implementation Draft
| Area | Current Draft | Volume 0/1 Requirement |
|------|---------------|-------------------------|
| State Management | Provider | Riverpod |
| Navigation | Navigator | GoRouter |
| Backend | Firebase (Auth/Firestore) | Supabase only |
| Wallet | Partial model only | Full wallet/merchant balance, Monnify integration |
| Chat | Basic text only | Full chat (media, reactions, replies, etc.) + voice calls |
| Groups | Not implemented | Full group features |
| Status | Not implemented | Full status features |
| Bill Payments | Basic UI only | VTpass integration, wallet‑only |
| Referral/Coupon Systems | Not implemented | Full features |
| Reviews/Wishlist/Following | Not implemented | Full features |
| Saved Addresses | Not implemented | Full features |
| Dispute Resolution | Not implemented | Full features |
| Notifications | Not implemented | In‑app/email |
| System Announcements | Not implemented | Full features |
| Merchant Lifecycle | Not implemented | Full lifecycle |
| Admin Panel | Not implemented | Full panel |
| Merchant Dashboard | Basic UI only | Full dashboard |
