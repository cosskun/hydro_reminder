# İçsene (Go Sip)

Water tracking and hydration reminder app (Flutter, Android and iOS).

- Daily goal from weight, age and gender; quick logging with presets and beverages
- Full-screen alarms with snooze, time-of-day mascot widgets, Quick Settings tile (Android)
- Home Screen widgets, Siri and Shortcuts, Live Activity (iOS)
- Optional Apple Health / Health Connect water sync
- All data stays on the device; there is no account and no server

## Develop

```
flutter pub get
flutter test
flutter run
```

Releases are built by the GitHub workflows in `.github/workflows` when a `v*` tag is pushed.

## Release signing (Android)

Create `android/key.properties` (git-ignored) with `storeFile`, `storePassword`,
`keyAlias` and `keyPassword`. Without it the release build is signed with the debug key,
which Google Play rejects.