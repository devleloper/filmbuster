# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
A release tag `vX.Y.Z` matches `version: X.Y.Z+N` in `pubspec.yaml`; the build
number `N` grows with every store or web build.

## [Unreleased]

### Added

- The macOS window has no title bar: the app fills it to the rounded corners,
  and its pages lie on Liquid Glass, or on a blurred desktop before macOS 26.
- A layered app icon for iOS and macOS with default, dark, clear and tinted
  looks, and matching launcher icons rendered from Icon Composer for Android
  and the web.
- Smart source selection with automatic server-side ranking, pre-buffering,
  and seamless fallback to the next source if playback fails.
- Voice search and an on-screen virtual keyboard for remote-controlled and
  touch search.
- Redesigned VR mode selector with spatial passthrough and cinema options.

### Changed

- Backgrounds and panels are neutral black instead of blue, and the light
  behind pages is a warm shade of the brand yellow on every screen.
- The studio is no longer named above a film's title. Credits and licences stay
  on the film's page and in About.
- Building for iOS and macOS needs Xcode 26 or later.
- Android release builds no longer fall back to the debug keystore when
  `android/key.properties` is missing; they stay unsigned unless signing is
  configured.
- Cinema mode retries connecting automatically when the app returns to the
  foreground, and native `libmpv` verifies TLS certificates explicitly.

## [1.1.0] - 2026-12-23

A new look for every screen, on phones and on the desktop, and more dependable
quality switching in the player.

### Added

- Home opens with a full-width film still that changes by itself. Arrows, dots,
  a swipe or the arrow keys change the film, and a button pauses the change.
- Pages take their light from the film they show.
- The film page, search results and filmographies show a film's still, its
  tagline and a longer description. The demo texts are translated to Russian.
- Search suggests films before the first query. On phones, Cancel closes the
  keyboard and returns to the last results.
- The source picker shows the file size of every quality.
- Larger stills of the demo films.
- Refresh and About are on Home on every screen size.

### Changed

- The interface uses the Inter typeface instead of Poppins.
- On the desktop the side rail appears from a window width of 1000 instead
  of 900.
- The player has new controls, with separate layouts for portrait, landscape
  and the desktop. The quality and track menus open next to their button there.

### Fixed

- Changing the quality keeps the position and stays paused if the film was
  paused. If the new quality fails to open, the previous one continues.
- On the web, changing the quality no longer leaves the film paused.
- If a film stops because of the network and cannot continue, the player keeps
  the position and lets you try again or leave.
- Errors and notices in the player, such as a quality that did not open, are
  visible.
- Changing the quality during a seek or a stalled stream no longer starts the
  film from the beginning.
- Full screen on a phone held sideways and on a tablet makes the picture fill
  the screen, and `Z` does the same on a keyboard.
- With a remote, the way down from the search field reaches suggestions and
  the retry button, not only results.
- With large text, the navigation bar no longer covers the buttons next to it.
- On the web demo, "Got it" in the note about Cinema no longer empties the app,
  and neither does the browser's Back button after the player.
- Errors about the server address and the list of server features follow the
  language of the interface.
- The consent for Cinema can be read in low windows with large text.
- On the web, changing the film or person in the address opens the new page.

### Removed

- The Lottie, animation and carousel packages. The loading indicator is drawn by the app.

## [1.0.0] - 2026-12-16

First public release.

### Added

- **Demo Mode (default on first launch):** bundled offline catalogue of six
  open movies by the Blender Foundation (Big Buck Bunny, Elephants Dream,
  Sintel, Tears of Steel, Cosmos Laundromat, Spring) working with zero server,
  account, or credentials.
- **Cinema Mode with runtime switching:** compact `Demo ↔ Cinema` header switch
  that switches modes without restarting or rebuilding, using isolated `get_it`
  dependency scopes, isolated caches/watch history, and active playback session
  cleanup before disconnecting.
- **Versioned consent & server onboarding:** explicit EN/RU Cinema Mode consent
  dialog (`cinema-consent-1`), Connect Server flow with `/healthz` +
  `/capabilities` probing and clear reachability states, plus self-hosted web
  support (`CINEMA_WEB=same-origin` vs standalone `CINEMA_WEB=off`).
- **OpenAPI 1.3.0 Cinema client:** Home Continue Watching rail, Detail playable
  sources sheet, legal "Where to watch" streaming/rent/buy availability by
  region with JustWatch attribution, and personal self-hosted media library
  playback.
- **Player upgrades:** server playback session lifecycle (`POST/DELETE
  /api/v1/playback`), HLS fMP4 playback, transparent signed-URL renewal,
  external WebVTT subtitles with "Off" option, audio track and bitrate cap
  selection, resume positions, offline reconnect banner, keyboard/D-pad
  shortcuts, Picture-in-Picture (web & Android), and experimental mobile VR
  cinema mode.
- **EN/RU localization:** full English and Russian translations via
  `flutter_localizations` and `intl`.
- **Quality, privacy & store readiness:** `tool/ci.sh --build-web`, automated
  Clean Architecture boundary tests, iOS `PrivacyInfo.xcprivacy` +
  `ITSAppUsesNonExemptEncryption=false`, Android `network_security_config.xml` +
  `allowBackup="false"`, `PRIVACY.md`, MIT license, `NOTICE` with
  LGPL/CC-BY/TMDB attributions, and community files.

### Security

- Private-network enforcement for plaintext `http://` server URLs (strict IPv4,
  IPv6, `.local`/`.ts.net`, and port bounds validation); public hosts require
  `https://`.
- URL query string and userinfo credential redaction in app logs; release
  builds log nothing by default.
- URL-encoded dynamic path segments and HTTPS-only public transport policy via
  Android Network Security Config and iOS App Transport Security.

[Unreleased]: https://github.com/devleloper/filmbuster/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/devleloper/filmbuster/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/devleloper/filmbuster/releases/tag/v1.0.0
