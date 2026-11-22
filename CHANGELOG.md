
# Changelog

All notable changes to this project will be documented in this file.

---

## [Unreleased]
### Added
- **Complete Merchant System**
  - Merchant Application Screen with form, logo/banner upload, category selection, and submit for review
  - Merchant Dashboard Screen with stats, recent products, quick actions
  - Merchant Store Management Screen for editing store details, logo/banner
  - Product Form Screen for adding/editing products, multiple image uploads
  - MerchantService expanded with: create/update merchant, upload logo/banner, product CRUD, upload product images
  - MerchantRepository updated with all new service methods
  - GoRouter routes added: `/merchant/apply`, `/merchant/dashboard`, `/merchant/store`, `/merchant/product`, `/merchant/product/:productId`
  - MainScreen Merchant section auto-updates based on merchant status (not applied → apply, pending → pending, approved → open dashboard, rejected → reapply)
  - Integration with Supabase Storage for logo/banner/product images
### Updated
- `PROJECT_SPECIFICATION.md` updated to reflect completed Merchant System
- `MainScreen` Merchant section with proper onTap callbacks
- Project fully passes `flutter analyze`

---

## [Unreleased]
### Added
- **Milestone 2: User Profile & Wallet Module**
  - Complete user profile feature with: profile view/edit, avatar upload (via Supabase Storage), username/full name/bio/phone number editing
  - Complete wallet feature with: wallet overview, wallet balance display, merchant balance display, transaction history, transaction list items
  - Wallet funding architecture with placeholder for Monnify integration (services/repos/providers in place)
  - New features following Feature-First Modular Architecture:
    - `lib/features/profile/` (providers, repos, services, screens)
    - `lib/features/wallet/` (models, providers, repos, services, screens, widgets)
  - Wallet models: Wallet, WalletTransaction, WalletTransactionType, WalletTransactionStatus
  - GoRouter routes added: `/profile/edit`, `/wallet`, `/wallet/transactions`
  - MainScreen Profile tab completely redesigned with all sections (Account, Wallet, Merchant, General, Logout)
### Updated
- `PROJECT_SPECIFICATION.md` updated to reflect completed Milestone 2
- `MainScreen` Profile tab with complete UI integrating UserProfile and Wallet features
- `router.dart` with new routes for Profile and Wallet features
- Project fully passes `flutter analyze` with all errors resolved (only remaining deprecated info messages)

---

## [1.0.0] - TBD
- Initial release

