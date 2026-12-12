# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
A release tag `vX.Y.Z` matches `version: X.Y.Z+N` in `pubspec.yaml`; the build
number `N` grows with every store or web build.

## [Unreleased]

## [1.0.0] - 2026-12-09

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

[Unreleased]: https://github.com/devleloper/filmbuster/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/devleloper/filmbuster/releases/tag/v1.0.0
