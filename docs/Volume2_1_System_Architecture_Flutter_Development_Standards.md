# ZealChat Documentation — Volume 2.1: System Architecture &amp; Flutter Development Standards

**Version:** 2.0.0  
**Status:** Active (Updated to Simplified Feature-First Modular Architecture)  
**Last Updated:** 10 July 2026

---

## 1. Purpose
Defines architectural standards for every Flutter feature in ZealChat. No full Clean Architecture layers (no data/domain/presentation separation, no repo interfaces/use cases) unless a future requirement explicitly justifies adding them! Keep it modular, simple, and practical for a small team!

---

## 2. Primary Goals
- Modular
- Easy to maintain/test/scale
- Offline-ready
- Responsive (Android &amp; Flutter Web)
- Production-ready
- Minimal unnecessary complexity/generated files

---

## 3. Technology Stack
- **Frontend**: Flutter Stable
- **Backend**: Supabase (Firebase deprecated/removed)
- **Database**: PostgreSQL (via Supabase)
- **Authentication**: Supabase Auth (email + phone number)
- **State Management**: Riverpod (only allowed; NO Provider/Bloc/Cubit/GetX/global mutable state)
- **Navigation**: GoRouter (only allowed; NO MaterialPageRoute/Navigator.push() for app navigation)
- **Storage**: Supabase Storage
- **Realtime**: Supabase Realtime
- **Local Storage**: Hive CE, Flutter Secure Storage
- **Data Classes**: Simple immutable Dart classes; use `json_serializable` **only** when needed (no Freezed by default!)
- **Build Tools**: `build_runner` only when necessary (minimize generated files!)
- **HTTP**: Dio (only for custom HTTP requests when required)

---

## 4. Project Structure (Feature-First Modular)
```
lib/
├── app/                    # App-level config only
│   ├── app.dart           # App initialization
│   ├── router.dart        # GoRouter config
│   ├── theme.dart         # App theme
│   └── providers.dart     # Global/shared providers (if any)
├── core/                  # Shared across entire app (no feature dependencies)
│   ├── config/            # Supabase config, env config
│   ├── constants/         # App constants
│   ├── extensions/        # Dart/Flutter extensions
│   ├── utils/             # Logging, validators, helpers
│   └── exceptions/        # Custom exceptions
├── shared/                # Reusable UI only (no feature-specific logic)
│   ├── buttons/
│   ├── dialogs/
│   ├── cards/
│   ├── loading/
│   ├── errors/
│   ├── avatars/
│   └── forms/
└── features/              # Isolated feature modules (each owns its own code; no cross-feature dependencies except core/shared)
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

## 5. Feature Structure (Every Feature Exactly This)
```
lib/features/[feature_name]/
├── models/            # Simple immutable Dart models; json_serializable only when needed
├── providers/         # Riverpod providers
├── repositories/      # Repositories (only concrete implementations; no interfaces!)
├── services/          # Services for external systems (Supabase, Monnify, etc.)
├── screens/           # Feature screens
└── widgets/           # Feature-specific widgets (shared ones go in lib/shared/)
```

---

## 6. Data Flow (Simplified)
`Screen → Provider → Repository → Service → Supabase/external system`

---

## 7. Rules & Guidelines
All rules from ARCHITECTURE.md apply! Key points recap:
- No Clean Architecture layers unless explicitly needed!
- No Freezed by default!
- No generated files unless there is a clear documented benefit!
- No repo interfaces/use cases unless required by a future requirement!
- All other rules (state management, navigation, auth, themes, forms, error handling, etc.) remain the same!

---

## Final Instruction
Architecture is mandatory for every feature! Consistency is priority over personal preferences!
