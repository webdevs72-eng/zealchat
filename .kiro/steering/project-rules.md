# ZealChat Flutter Project Rules

## Build & Compilation Rules

### Flutter Clean
**NEVER run `flutter clean` without explicit user permission.**

The user must explicitly ask for `flutter clean` to be executed. Do not suggest or run it automatically, even when troubleshooting build issues.

## Development Workflow

- Always use `flutter build apk --release` for production builds
- Test on both emulator and physical devices
- Install builds using `adb install -r` for faster updates
