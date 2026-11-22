
# ZealChat Documentation — Volume 1: Product Vision &amp; Business Requirements

**Version:** 1.0.0  
**Status:** Active  
**Last Updated:** 10 July 2026

---

## 1. Introduction
ZealChat is a communication‑first super application that combines messaging, digital commerce, merchant services, bill payments, and a unified digital wallet into one seamless platform.

Unlike traditional marketplace applications, communication is the foundation of ZealChat. Commerce, digital services, and financial transactions are designed to naturally extend from conversations between people and businesses.

The objective of ZealChat is to eliminate the need for multiple applications by providing one secure, scalable ecosystem where users can communicate, buy products, manage businesses, and access digital services.

---

## 2. Product Vision
To become Nigeria's leading communication‑first digital ecosystem where individuals and businesses connect, communicate, trade, and manage everyday digital services through one trusted platform.

---

## 3. Mission
Provide users with a simple, secure, and reliable platform that combines communication, commerce, and financial services without unnecessary complexity. Every feature should improve communication, trust, convenience, and business growth.

---

## 4. Core Philosophy
The following principles guide every feature of ZealChat:

### Communication First
Messaging is the foundation of the platform. Users should always be able to communicate naturally with friends, customers, and merchants. Commerce should never interrupt communication.

### Wallet‑Centric Transactions
Every payment inside ZealChat flows through the user's wallet. There are no direct customer‑to‑merchant payments. This provides consistent payment experience, secure refunds, transaction history, dispute handling, and financial auditing.

### Trust &amp; Transparency
Trust is essential. Achieved through verified merchants, order tracking, disputes, escrow‑based payments, audit logs, and transparent transaction history.

### Simplicity
Although ZealChat contains many features, users should never feel overwhelmed. The interface should remain clean, intuitive, and familiar.

### Scalability
Every feature must be designed with long‑term growth in mind. The platform architecture should comfortably support future expansion without requiring major redesigns.

---

## 5. Target Users
ZealChat serves three primary user roles:

### Customer
Can:
- Create an account
- Manage profile
- Fund wallet
- Browse merchants
- Purchase physical/digital products
- Buy digital services
- Chat with other users
- Create group chats
- Post status updates
- Manage saved addresses
- Leave product reviews after verified purchases
- Save products to a wishlist
- Follow merchants
- Participate in referrals
- Use eligible coupons
- Open disputes when necessary

Retains all customer functionality even after becoming a merchant.

### Merchant
Has access to every customer feature plus:
- Merchant dashboard
- Store management
- Product management
- Inventory management
- Delivery configuration
- Digital/physical product sales
- Order management
- Analytics
- Coupons
- Withdrawal requests
- Customer messaging
- Store settings
- Operating hours
- Vacation mode

Remains a regular platform user.

### Administrator
Manages the entire platform including:
- Users
- Merchants
- Merchant verification
- Wallet operations
- Orders
- Disputes
- System announcements
- Coupons
- Referrals
- Bill services
- API configuration
- Analytics
- Platform settings

---

## 6. Platform Modules (Version 1)
- Authentication
- User Profiles
- Wallet
- Marketplace
- Merchant Dashboard
- Orders
- Chat
- Groups
- Status
- Bill Payments
- Referral System
- Coupon System
- Search
- Notifications
- Dispute Resolution
- System Announcements
- Settings
- Admin Panel

---

## 7. Marketplace
Connects customers with verified merchants. Home screen should showcase system announcements (when active), sponsored merchants, featured merchants, merchant categories, trending merchants, recommended merchants, recently viewed merchants, featured products, and newest merchants. Only approved merchants are visible to customers.

---

## 8. Merchant Stores
Every approved merchant has a dedicated storefront that displays business information, verification badge, sponsored badge (if applicable), operating hours, vacation mode, delivery locations, delivery fees, products, ratings, and reviews. Each merchant has a unique shareable store link.

---

## 9. Products
Merchants may sell:
- Physical products (require delivery details)
- Digital products (require only customer notes when necessary; fulfilment via direct communication between merchant and customer after order acceptance)

---

## 10. Orders
Each order belongs to a single merchant. Version 1 does not support multi‑merchant checkout. Orders progress through defined lifecycle stages including payment, acceptance, preparation, delivery, completion, cancellation, refund, and dispute. Payments are held securely until order completion according to the platform's financial rules.

---

## 11. Wallet
Wallet is the financial center of ZealChat. Every platform payment uses wallet balance. Wallet funds may be used for merchant purchases, bill payments, and future platform services. Users fund wallets through Monnify. Merchants withdraw earnings from their merchant balance after completed orders. Wallet‑to‑wallet transfers are not included in Version 1.

---

## 12. Merchant Balance
Merchant balance is separate from customer wallet balance. Completed orders credit merchant balances. Rejected orders trigger refunds to customers. Withdrawals require platform validation before processing.

---

## 13. Chat
Primary feature of ZealChat. Users may:
- Send text messages, images, videos, files, voice notes, reactions, replies, forwards
- Pin chats
- Archive chats
- Delete messages for everyone
- View typing indicators
- View online status
- View last seen
- View message delivery status
- View read receipts

Voice calling is included in Version 1. Video calling is planned for a future release.

---

## 14. Groups
Users may create groups, invite members, approve join requests, promote administrators, remove members, manage group settings. Users may only directly add contacts with whom they have previously chatted.

---

## 15. Status
Supports text, images, videos, captions, colored backgrounds, replies, reactions. Statuses automatically expire after twenty‑four hours; expired content should be permanently removed from storage according to platform retention policies.

---

## 16. Bill Payments
Users may purchase supported digital services through VTpass using wallet balance. Supported categories include airtime, mobile data, electricity, cable television, water, and betting. Future services may be added without redesigning the platform.

---

## 17. Referral System
Users receive referral rewards for inviting new users. Referral rewards generate marketplace coupons. Referral coupons may only be used during merchant product checkout. Referral rewards must follow administrator‑defined eligibility rules.

---

## 18. Coupon System
Two coupon categories:
- Marketplace coupons: Used only for merchant purchases
- Bill coupons: Used only for bill payments

Administrators define validity, expiration, usage limits, eligibility, and reward conditions.

---

## 19. Search
Global search allows users to search merchants, products, users, chats, and groups. Must be fast, relevant, and responsive.

---

## 20. Reviews
Only verified purchasers may submit product reviews. Reviews may include star rating, written feedback, and images. Merchants cannot review their own products.

---

## 21. Wishlist &amp; Following
Users may save favorite products and follow favorite merchants. Following a merchant enables future notification capabilities and improves personalized recommendations.

---

## 22. Saved Addresses
Users may maintain multiple delivery addresses (e.g., Home, Office, Family). Select an address during checkout for physical products.

---

## 23. Dispute Resolution
Customers may open disputes for completed or active orders when necessary. Disputes create a communication channel between customer, merchant, and administrator. Administrators review evidence before determining the final outcome.

---

## 24. Notifications
Version 1 supports in‑app notifications and email notifications. Push notifications are planned for a future release.

---

## 25. System Announcements
Administrators may publish platform‑wide announcements supporting text, images, priority levels, start date, end date, and target audience. Announcements appear on the Home screen and within the notification center while active.

---

## 26. Merchant Verification
Merchant lifecycle stages: Draft → Pending Verification → Under Review → Approved → Suspended → Rejected → Archived. Only approved merchants appear publicly.

---

## 27. Success Criteria
Version 1 is considered successful when users can communicate naturally, purchase products securely, pay bills successfully, manage wallet funds, operate merchant stores, resolve disputes fairly, receive important announcements, and use the platform confidently without confusion.

---

## 28. Future Expansion
Future releases may include wallet‑to‑wallet transfers, video calling, merchant business agents, AI‑powered assistance, loyalty rewards, advanced analytics, and additional digital services. Future functionality should extend the existing architecture rather than replacing it.

---

## 29. Final Business Rule
Every feature developed for ZealChat must strengthen one or more of:
- Communication
- Commerce
- Trust
- Financial security
- User convenience
- Long‑term scalability

Features that do not contribute to these principles should not be included in Version 1 without documented justification.

