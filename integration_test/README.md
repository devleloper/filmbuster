# Integration tests

These tests start the real app on a device and drive it end to end.

Run one file per `flutter test` invocation. On macOS, running the whole folder
fails on the second file with "log reader stopped unexpectedly".

Keep one `testWidgets` per file: `app.main()` registers the app's singletons
and nothing resets them, so a second test in the same file would start on top
of the first one's state.

From `client/`:

```bash
# Demo mode (no API_BASE_URL): plays an open movie from Detail and returns.
flutter test integration_test/demo_playback_test.dart -d macos

# A build with API_BASE_URL against a running backend: live Home rails and Detail.
flutter test integration_test/live_backend_smoke_test.dart -d macos \
  --dart-define=API_BASE_URL=http://localhost:8080
```

Replace `-d macos` with a simulator or emulator id (`flutter devices`) to run
on iOS or Android. Each file skips its tests, with the reason, when the app is
built for the other mode.

Framework errors and uncaught async errors fail the test. On web the app's
guarded zone catches async errors, so they do not fail the test there.
