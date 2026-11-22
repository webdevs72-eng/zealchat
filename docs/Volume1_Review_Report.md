
# ZealChat Volume 1 Review Report

**Last Updated:** 10 July 2026  
**Reviewed Document:** Volume 1 — Product Vision &amp; Business Requirements

---

## 1. Summary of the Product Vision
ZealChat aims to become Nigeria's leading communication‑first digital ecosystem, combining messaging, digital commerce, merchant services, bill payments, and a unified digital wallet into one seamless platform.

---

## 2. Business Rules Learned
- Communication is the foundation; commerce extends from conversations.
- Every payment must flow through the user's wallet; no direct customer‑to‑merchant payments.
- Trust must be built through verified merchants, escrow payments, audit logs, etc.
- Only verified purchasers may leave product reviews; merchants cannot review their own products.
- Only approved merchants are visible publicly; rejected/suspended/pending/archived remain hidden.
- Each order is single‑merchant only; no multi‑merchant checkout in Version 1.
- Wallet‑to‑wallet transfers are not included in Version 1.
- Statuses expire after 24 hours and must be removed from storage.

---

## 3. Core Platform Modules (Version 1)
Authentication, User Profiles, Wallet, Marketplace, Merchant Dashboard, Orders, Chat, Groups, Status, Bill Payments, Referral System, Coupon System, Search, Notifications, Dispute Resolution, System Announcements, Settings, Admin Panel.

---

## 4. New Requirements Introduced in Volume 1
- Escrow‑based order payments
- Merchant balance (separate from customer wallet)
- Verified‑purchaser‑only reviews
- Merchant lifecycle stages (Draft → Pending Verification → Under Review → Approved → Suspended → Rejected → Archived)
- 24‑hour status expiry
- In‑app + email notifications
- System announcements (priority, start/end dates, audience targeting)
- Wallet funding via Monnify
- Bill payments via VTpass
- Referral system with marketplace coupon rewards
- Separate marketplace vs. bill coupons

---

## 5. Features Planned for Version 1
See `docs/implementation_backlog.md` for full prioritized list.

---

## 6. Future Roadmap Items
- Wallet‑to‑wallet transfers
- Video calling
- Merchant business agents
- AI‑powered assistance
- Loyalty rewards
- Advanced analytics
- Additional digital services

---

## 7. Expected Architectural Impact
- Must follow Volume 0 architecture rules (Riverpod, GoRouter, Supabase only, repository/service layers, no business logic in UI)
- Offline‑first approach
- Strong separation of concerns

---

## 8. Expected Database Impact
- Must implement audit trail for all financial transactions
- Must implement merchant lifecycle state management
- Must implement review verification checks
- Must handle status expiry and automatic removal from storage
- Must implement Supabase RLS policies for security (per Volume 0 requirements)

---

## 9. Risks or Implementation Considerations
- Migration from Firebase to Supabase will require careful data migration planning (though Volume 0 says existing implementation is just a draft)
- Escrow payment logic must be thoroughly tested
- Third‑party integrations (Monnify, VTpass, Agora) require proper error handling and fallbacks
- Offline messaging sync logic must be robust

---

## 10. Items Intentionally Deferred Until Later Volumes
- Exact architecture patterns (Volume 2)
- Exact database schema and RLS (Volume 3)
- Exact UI/UX design (Volume 4)
- Exact external integration specs (Volume 8)
- Testing and deployment (Volume 9)

