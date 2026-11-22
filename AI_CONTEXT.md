
# ZealChat AI Context

**Version:** 1.0.0  
**Last Updated:** 10 July 2026

---

## Overview
This file captures all major architectural decisions and permanent rules for ZealChat. Keep it to 1‑2 pages, no fluff.

---

## Project Identity
- **Name:** ZealChat
- **Purpose:** Communication‑first super app (messaging + commerce + wallet + bills) for Nigeria
- **Target Platforms:** Flutter (Android + Web)
- **Key Rule:** Documentation is single source of truth; no assumptions without checking docs.

---

## Technology Stack (Permanent)
| Layer               | Choice                                                                 |
|---------------------|-----------------------------------------------------------------------|
| Frontend            | Flutter Stable                                                        |
| Backend             | Supabase only (Firebase deprecated/removed)                           |
| Database            | PostgreSQL (Supabase)                                                 |
| Auth                | Supabase Auth (email + phone)                                         |
| State Management    | Riverpod only (NO Provider/Bloc/Cubit/GetX/global mutable state)      |
| Navigation          | GoRouter only (NO MaterialPageRoute/Navigator.push())                 |
| Storage             | Supabase Storage + Hive CE + Flutter Secure Storage                   |
| Realtime            | Supabase Realtime                                                     |
| Data Classes        | Simple immutable Dart classes; `json_serializable` **only** when needed; NO Freezed by default |
| HTTP                | Dio (only for custom external requests)                               |
| External Integrations | Monnify (wallet funding), VTpass (bill payments), Agora (voice calling) |

---

## Architecture (Permanent)
- **Pattern:** Feature‑First Modular Architecture (no enterprise Clean Architecture layers!)
- **Project Structure:**
  ```
  lib/
  ├── app/              # App‑level config only (app.dart, router.dart, theme.dart, providers.dart, init)
  ├── core/             # Shared across app (config, constants, extensions, utils, exceptions; NO feature dependencies)
  ├── shared/           # Reusable UI only (buttons, dialogs, cards, avatars, forms; NO business logic)
  └── features/         # Isolated feature modules (no cross‑feature dependencies except via core/shared)
      └── [feature]/
          ├── models/
          ├── providers/
          ├── repositories/
          ├── services/
          ├── screens/
          └── widgets/
  ```
- **Mandatory Data Flow:** Screen → Riverpod Provider → Repository → Service → Supabase/external API
- **Startup Flow:** Flutter init → Hive → Flutter Secure Storage → Supabase → local session → connectivity → cache restore → session validate → realtime → launch.

---

## Key Architectural Rules
1. **No skipping layers:** No direct Service calls from Providers; no direct Supabase calls from UI/Screens/Providers.
2. **No enterprise bloat:** No repository interfaces; no use‑case abstractions; keep code simple and practical for small team.
3. **Local storage:** Flutter Secure Storage for tokens/secrets; Hive for read‑only caches (never secrets!).
4. **Offline‑first:** Queue actions (send messages, upload media, edit profile) until connected; auto‑sync on reconnect.
5. **Conflict resolution:** Server data ALWAYS authoritative; never silently overwrite important user data.
6. **Realtime:** Use only where necessary (chats, typing, read receipts, orders, wallet, disputes, announcements).
7. **Pagination:** Required for all large collections (products, chats, messages, orders, status, notifications, search results).
8. **Navigation guards:** GoRouter redirects automatically based on auth/email/phone verification, merchant status, suspension, session expiration.
9. **Security:** Never trust client validation; all financial actions validated by backend; no secrets in client code.
10. **Code quality:** Avoid duplicates; reuse components; small composable widgets; no business logic in UI.
11. **Documentation files:** Keep only README.md, PROJECT_SPECIFICATION.md, ARCHITECTURE.md, CHANGELOG.md, AI_CONTEXT.md; no extra enterprise docs.

---

## External Integrations (V1)
| Service       | Purpose                                                                 |
|---------------|-------------------------------------------------------------------------|
| Monnify       | Wallet funding                                                          |
| VTpass        | Bill payments (airtime, data, electricity, cable TV, water, betting)    |
| Agora         | Voice calling (video deferred)                                          |

---

## Future Features (Deferred)
- Wallet‑to‑wallet transfers
- Push notifications
- Video calling
- AI‑powered assistance
- Loyalty rewards

