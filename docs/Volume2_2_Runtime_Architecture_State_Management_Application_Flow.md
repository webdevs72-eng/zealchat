# ZealChat Documentation — Volume 2.2: Runtime Architecture, State Management & Application Flow

**Version:** 1.0.0  
**Status:** Active  
**Last Updated:** 10 July 2026

---

## 1. Purpose
Defines how ZealChat behaves while running, covering state management, navigation, repositories, services, local storage, offline behavior, realtime updates, error handling, performance, etc. Rules apply to every feature!

---

## 2. Application Startup Flow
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

## 3. State Management
Only Riverpod allowed! Use simplest provider that satisfies the feature (Provider, FutureProvider, StreamProvider, AsyncNotifier, Notifier). Avoid unnecessary complexity!

---

## 4. Provider Responsibilities
**Allowed**: Load data, expose state, handle loading/refresh/pagination state, trigger repository actions
**Forbidden**: Call Supabase/Monnify/VTpass directly, perform SQL, contain UI code

---

## 5. Repository Responsibilities
Each feature owns its repository (e.g., AuthenticationRepository, ChatRepository, WalletRepository, MarketplaceRepository, MerchantRepository, OrderRepository, ServicesRepository). Responsibilities: retrieve/save/cache data, merge local/remote data, handle pagination, normalize responses, hide implementation details from providers!

---

## 6. Service Responsibilities
Services communicate with external systems only! Examples: SupabaseService, StorageService, MonnifyService, VTpassService, AgoraService, ConnectivityService, NotificationService. Single responsibility per service; no knowledge of Flutter widgets!

---

## 7. Data Flow
*NO SKIPPING LAYERS!*
Screen → Riverpod Provider → Repository → Service → Supabase / External API

---

## 8. Navigation
Only GoRouter allowed! Declarative navigation! Support public routes, authenticated routes, merchant routes, protected routes, deep links, store links, profile links, unknown routes!

---

## 9. Route Protection
Router automatically redirects users based on: authentication, email verification, phone verification, merchant approval status, account suspension, session expiration. No manual navigation around security restrictions!

---

## 10. Authentication State
Auth state updates automatically across the entire app! Examples: login/logout/session restored/token refreshed/merchant approved/rejected/profile updated. UI reacts without manual refreshes!

---

## 11. Local Storage
- **Flutter Secure Storage**: Access tokens, refresh tokens, sensitive credentials
- **Hive**: Cached user profile, chats, messages, merchants, products, settings, recent searches, bill history, wallet history (read‑only cache)
*Never store sensitive secrets in Hive!*

---

## 12. Caching Strategy
- **High Priority**: Chats, messages, contacts, user profile, merchant profile, settings
- **Medium Priority**: Products, categories, recent searches, bill history
- **Low Priority**: Notifications, status feed, coupons
*Cache automatically refreshes when internet is available!*

---

## 13. Offline Philosophy
ZealChat remains useful offline! Users immediately know which features are fully available/read-only/temporarily unavailable! Application never appears broken!

---

## 14. Offline Features
- **Available Offline**: Read old chats, read downloaded media, browse cached merchants/products, view wallet history/profile/saved addresses/previous orders
- **Unavailable Offline**: Fund wallet, bill payments, merchant withdrawals, remote user search, voice calls, realtime updates
- **Queue Until Connected**: Send messages, upload media, create status, react to messages, order updates, profile edits (auto‑sync when connectivity returns!)

---

## 15. Synchronization
When internet returns: reconnect Supabase/realtime, upload queued actions, refresh modified records, resolve conflicts, update providers, notify user if sync fails!

---

## 16. Conflict Resolution
Server data is ALWAYS authoritative! Retrieve newest server version, merge when possible, ask user only when required. Never silently overwrite important info!

---

## 17. Realtime
Use realtime only where necessary!
- **Required**: Chats, typing indicators, online status, last seen, read receipts, message delivery, merchant order updates, wallet updates, disputes, announcements
- **Optional**: Merchant analytics, live counters
*Avoid unnecessary realtime subscriptions!*

---

## 18. Connectivity
Continuously monitor internet availability! Connectivity changes update UI automatically; users clearly know when they are offline!

---

## 19. Pagination
Use pagination for large collections (products, chats, messages, orders, status, notifications, search results). Avoid loading large datasets at once!

---

## 20. Refresh Behavior
Users can manually refresh supported screens! Automatic refresh after important actions, but avoid unnecessary repeated API requests!

---

## 21. Search
Search supports debouncing, pagination, cached recent searches, fast local filtering where applicable! Remote search only when necessary!

---

## 22. Error Handling
Every repository operation returns meaningful results! Expected errors: network unavailable, authentication expired, permission denied, validation failed, resource not found, unexpected server error. Never expose technical error messages to users!

---

## 23. Retry Policy
Transient failures support retry (temporary network failures, Supabase timeout, media upload interruption). Retry never duplicates operations!

---

## 24. Logging
- **Development**: Detailed logging enabled
- **Production**: Minimal logging; NEVER log sensitive info (passwords, tokens, wallet balances in debug, API secrets!)

---

## 25. Media Handling
Media uploads in background where possible! Large uploads show progress, downloads support caching, image loading optimized, video thumbnails generated!

---

## 26. Performance Rules
Avoid unnecessary rebuilds, dispose unused controllers/subscriptions, cache expensive operations, lazy load data, avoid nested scroll issues, optimize long chat conversations!

---

## 27. Background Operations
Background tasks: queued message uploads, media uploads, synchronization, cache cleanup, expired status cleanup (server‑driven). Tasks pause safely if app closes unexpectedly!

---

## 28. Security
Never trust client validation alone! Every financial action validated by backend, wallet balance always from server, merchant permissions verified by backend, no service keys exposed in client!

---

## 29. Feature Independence
Each feature independently maintainable! Adding a new feature requires minimal changes to existing modules; avoid tight coupling!

---

## 30. Runtime Principles
Every runtime decision prioritizes: reliability, responsiveness, scalability, maintainability, offline usability, user experience, consistency! Make ZealChat feel fast, dependable, intuitive regardless of network!

---

## Final Instruction
All future implementations follow this runtime architecture! New features integrate with existing patterns; exceptions documented & justified first!
