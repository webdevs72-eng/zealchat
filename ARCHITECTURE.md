# ZealChat Architecture

**Version:** 2.2.0  
**Status:** Active (incorporates Volume 2.1, 2.2 & 2.3)  
**Last Updated:** 10 July 2026

---

## 1. Overview
ZealChat uses a **Feature-First Modular Architecture**, keeping things simple and practical for a small team (no full Clean Architecture layers unless explicitly needed). This document also defines runtime behavior (state management, navigation, local storage, offline behavior, etc.) from Volume 2.2.

---

## 2. Technology Stack
- **Frontend**: Flutter Stable (Android &amp; Web)
- **Backend**: Supabase (Firebase deprecated/removed)
- **Database**: PostgreSQL (via Supabase)
- **Authentication**: Supabase Auth (email + phone number)
- **State Management**: Riverpod (only allowed solution; NO Provider/Bloc/Cubit/GetX/global mutable state)
- **Navigation**: GoRouter (only allowed solution; NO MaterialPageRoute/Navigator.push() for app navigation)
- **Storage**: Supabase Storage
- **Realtime**: Supabase Realtime
- **Local Storage**: Hive CE, Flutter Secure Storage
- **Data Classes**: Simple immutable Dart classes; use `json_serializable` **only** where JSON serialization is required (no Freezed by default!)
- **Build Tools**: `build_runner` only when necessary (minimize generated files!)
- **HTTP**: Dio (only for custom HTTP requests when required)

---

## 3. Project Structure
```
lib/
├── app/                    # App-level config only
│   ├── app.dart           # App initialization (follows startup flow from Volume 2.2)
│   ├── router.dart        # GoRouter configuration
│   ├── theme.dart         # App theme
│   └── providers.dart     # Global/shared providers (if any)
├── core/                  # Shared across entire app (NO feature dependencies)
│   ├── config/            # Supabase config, environment config
│   ├── constants/         # App constants
│   ├── extensions/        # Dart/Flutter extensions
│   ├── utils/             # Logging, validators, helpers
│   └── exceptions/        # Custom exceptions
├── shared/                # Reusable UI only (NO feature-specific logic)
│   ├── buttons/
│   ├── dialogs/
│   ├── cards/
│   ├── loading/
│   ├── errors/
│   ├── avatars/
│   └── forms/
└── features/              # Isolated feature modules (each feature is independent)
    ├── authentication/
    ├── home/
    ├── chat/
    ├── status/
    ├── groups/
    ├── marketplace/
    ├── merchant/
    ├── orders/
    ├── wallet/
    └── ...
```

---

## 4. Feature Structure (Every Feature Exactly This)
```
lib/features/[feature_name]/
├── models/            # Simple immutable Dart models; use json_serializable only when needed
├── providers/         # Riverpod providers for state management
├── repositories/      # Repositories (only concrete implementations; no interfaces!)
├── services/          # Services for external systems (Supabase, Monnify, etc.)
├── screens/           # Feature screens
└── widgets/           # Feature-specific widgets (shared widgets go in lib/shared/)
```

---

## 5. Application Startup Flow (From Volume 2.2)
1. Flutter initialization
2. Hive initialization
3. Flutter Secure Storage initialization
4. Supabase initialization
5. Load local user session
6. Check internet connectivity
7. Restore cached application state
8. Validate Supabase session
9. Initialize realtime services
10. Launch application

*Start as quickly as possible; defer heavy operations until needed!*

---

## 6. State Management (From Volume 2.2)
Only Riverpod allowed! Use simplest provider that satisfies the feature (Provider, FutureProvider, StreamProvider, AsyncNotifier, Notifier). Avoid unnecessary complexity!

### Provider Responsibilities
**Allowed**: Load data, expose state, handle loading/refresh/pagination state, trigger repository actions  
**Forbidden**: Call Supabase/Monnify/VTpass directly, perform SQL, contain UI code

---

## 7. Repository Responsibilities (From Volume 2.2)
Each feature owns its repository (e.g., AuthenticationRepository, ChatRepository, WalletRepository, MarketplaceRepository, MerchantRepository, OrderRepository, ServicesRepository). Responsibilities: retrieve/save/cache data, merge local/remote data, handle pagination, normalize responses, hide implementation details from providers!

---

## 8. Service Responsibilities (From Volume 2.2)
Services communicate with external systems only! Examples: SupabaseService, StorageService, MonnifyService, VTpassService, AgoraService, ConnectivityService, NotificationService. Single responsibility per service; no knowledge of Flutter widgets!

---

## 9. Data Flow (From Volume 2.2)
*NO SKIPPING LAYERS!*
`Screen → Riverpod Provider → Repository → Service → Supabase / External API`

---

## 10. Navigation (From Volume 2.2)
Only GoRouter allowed! Declarative navigation! Support public routes, authenticated routes, merchant routes, protected routes, deep links, store links, profile links, unknown routes!

---

## 11. Route Protection (From Volume 2.2)
Router automatically redirects users based on: authentication, email verification, phone verification, merchant approval status, account suspension, session expiration. No manual navigation around security restrictions!

---

## 12. Authentication State (From Volume 2.2)
Auth state updates automatically across the entire app! Examples: login/logout/session restored/token refreshed/merchant approved/rejected/profile updated. UI reacts without manual refreshes!

---

## 13. Local Storage (From Volume 2.2)
- **Flutter Secure Storage**: Access tokens, refresh tokens, sensitive credentials  
- **Hive**: Cached user profile, chats, messages, merchants, products, settings, recent searches, bill history, wallet history (read‑only cache)  
*Never store sensitive secrets in Hive!*

---

## 14. Caching Strategy (From Volume 2.2)
- **High Priority**: Chats, messages, contacts, user profile, merchant profile, settings  
- **Medium Priority**: Products, categories, recent searches, bill history  
- **Low Priority**: Notifications, status feed, coupons  
*Cache automatically refreshes when internet is available!*

---

## 15. Offline Philosophy (From Volume 2.2)
ZealChat remains useful offline! Users immediately know which features are fully available/read-only/temporarily unavailable! Application never appears broken!

---

## 16. Offline Features (From Volume 2.2)
- **Available Offline**: Read old chats, read downloaded media, browse cached merchants/products, view wallet history/profile/saved addresses/previous orders  
- **Unavailable Offline**: Fund wallet, bill payments, merchant withdrawals, remote user search, voice calls, realtime updates  
- **Queue Until Connected**: Send messages, upload media, create status, react to messages, order updates, profile edits (auto‑sync when connectivity returns!)

---

## 17. Synchronization (From Volume 2.2)
When internet returns: reconnect Supabase/realtime, upload queued actions, refresh modified records, resolve conflicts, update providers, notify user if sync fails!

---

## 18. Conflict Resolution (From Volume 2.2)
Server data is ALWAYS authoritative! Retrieve newest server version, merge when possible, ask user only when required. Never silently overwrite important info!

---

## 19. Realtime (From Volume 2.2)
Use realtime only where necessary!
- **Required**: Chats, typing indicators, online status, last seen, read receipts, message delivery, merchant order updates, wallet updates, disputes, announcements  
- **Optional**: Merchant analytics, live counters  
*Avoid unnecessary realtime subscriptions!*

---

## 20. Connectivity (From Volume 2.2)
Continuously monitor internet availability! Connectivity changes update UI automatically; users clearly know when they are offline!

---

## 21. Pagination (From Volume 2.2)
Use pagination for large collections (products, chats, messages, orders, status, notifications, search results). Avoid loading large datasets at once!

---

## 22. Refresh Behavior (From Volume 2.2)
Users can manually refresh supported screens! Automatic refresh after important actions, but avoid unnecessary repeated API requests!

---

## 23. Search (From Volume 2.2)
Search supports debouncing, pagination, cached recent searches, fast local filtering where applicable! Remote search only when necessary!

---

## 24. Error Handling (From Volume 2.2)
Every repository operation returns meaningful results! Expected errors: network unavailable, authentication expired, permission denied, validation failed, resource not found, unexpected server error. Never expose technical error messages to users!

---

## 25. Retry Policy (From Volume 2.2)
Transient failures support retry (temporary network failures, Supabase timeout, media upload interruption). Retry never duplicates operations!

---

## 26. Logging (From Volume 2.2)
- **Development**: Detailed logging enabled  
- **Production**: Minimal logging; NEVER log sensitive info (passwords, tokens, wallet balances in debug, API secrets!)

---

## 27. Media Handling (From Volume 2.2)
Media uploads in background where possible! Large uploads show progress, downloads support caching, image loading optimized, video thumbnails generated!

---

## 28. Performance Rules
Avoid unnecessary rebuilds, dispose unused controllers/subscriptions, cache expensive operations, lazy load data, avoid nested scroll issues, optimize long chat conversations!

---

## 29. Background Operations (From Volume 2.2)
Background tasks: queued message uploads, media uploads, synchronization, cache cleanup, expired status cleanup (server‑driven). Tasks pause safely if app closes unexpectedly!

---

## 30. Security
Never trust client validation alone! Every financial action validated by backend, wallet balance always from server, merchant permissions verified by backend, no service keys exposed in client!

---

## 31. Feature Independence
Each feature independently maintainable! Adding a new feature requires minimal changes to existing modules; avoid tight coupling!

---

## 32. Naming Conventions
- Files/folders: snake_case; folders singular, lowercase  
- Classes: PascalCase  
- Variables/functions: camelCase  
- Constants: descriptive

---

## 33. Code Quality Rules
Avoid duplicate code! Prefer reusable methods/widgets! Single responsibility per function! Keep files reasonably sized! Document complex logic only when needed!

---

## 34. AI Development Rules (Mandatory)
Before generating any new code:
1. Search existing implementation  
2. Reuse existing components wherever possible  
3. NO duplicate models/repositories/services/providers!  
When refactoring:
- Preserve working functionality whenever possible!  
- Continuous improvement, not continuous rebuilding!

---

## 35. Runtime Principles
Every runtime decision prioritizes: reliability, responsiveness, scalability, maintainability, offline usability, user experience, consistency! Make ZealChat feel fast, dependable, intuitive regardless of network!

---

## 36. Backend & Database Design
See `docs/Volume3_Supabase_Backend_Database_Design.md` for complete Supabase schema, RLS, storage, realtime, and edge functions specification.
