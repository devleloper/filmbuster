# Filmbuster

[![CI](https://github.com/devleloper/filmbuster/actions/workflows/ci.yml/badge.svg)](https://github.com/devleloper/filmbuster/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/devleloper/filmbuster)](https://github.com/devleloper/filmbuster/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Cross-platform movie catalogue and streaming client in Flutter — runs offline in Demo mode out of the box, or connects to your own self-hosted Cinema backend at runtime without restarting.

![Home on the desktop: the film Spring with a full-width still and the shelf of six open movies](screenshots/home-desktop.webp)

## Quick start

Requirements: Flutter `3.47.x` stable (Dart `^3.10.3`). CI runs on Flutter `3.47.9`.

```bash
git clone https://github.com/devleloper/filmbuster.git
cd filmbuster
flutter pub get
flutter run                     # starts in Demo mode; no server or keys needed
```

## Runtime modes

Every build includes two modes that switch cleanly from the header toggle without restarting or rebuilding:

- **Demo mode (default on first launch).** Works immediately after `git clone` with no account, API key, or server. Uses a bundled offline catalogue of six open movies by the Blender Foundation and streams them directly from `video.blender.org`.
- **Cinema mode (opt-in).** Connects to your own self-hosted Filmbuster API `1.3.0` backend over your private network (or HTTPS). Proxies TMDB metadata and legal "Where to watch" availability (JustWatch attribution), and lists authorized playback sources advertised by `/api/v1/capabilities` (open movies, curated public-domain classics, and your personal self-hosted media library).

The client never embeds TMDB API keys, search indexers, or third-party media catalogues. Switching to Cinema mode for the first time presents an explicit versioned consent dialog (`en`/`ru`) confirming you will only access content you have the right to view.

## Features

- **Runtime Demo ↔ Cinema switch** next to the header logo, with isolated `get_it` dependency scopes, isolated caches/watch history, and automatic active playback-session cleanup before disconnecting.
- **Home, Search, film and person pages**: one featured film at a time, rows of popular, top-rated and trending films, Continue Watching, search (in Demo it forgives typos), a picker for sources and qualities, and regional "Where to watch" links.
- **Adaptive playback**: [media_kit](https://pub.dev/packages/media_kit) on Android, iOS, and macOS; HTML5 `<video>` + HLS on the web; Direct Play, HLS fMP4, external WebVTT subtitles, audio track & bitrate selection, resume positions, keyboard/D-pad shortcuts, Picture-in-Picture (web & Android), and an experimental mobile VR cinema mode.
- **Responsive touch & leanback layouts**: automatically adapts between phones, tablets, desktop side-rail, and TV D-pad navigation.
- **Localization**: English (`en`) and Russian (`ru`).
- **About & transparency**: live server connection status, TMDB attribution and logo, per-film open-movie credits, and full open-source licenses.

## Platforms

| Platform | How to get it | Notes |
| --- | --- | --- |
| **Web** | Prebuilt release bundles (`Demo` & self-hosted `same-origin`) | Served standalone (`CINEMA_WEB=off`) or by your backend's `WEB_ROOT` (`CINEMA_WEB=same-origin`) |
| **macOS** | Build from source | Native desktop app (`flutter build macos --release`, Xcode 26+); notarized DMG requires owner `Developer ID Application` signing |
| **Android** | Build from source | Phones, tablets, and Android TV (D-pad / leanback); HTTPS Network Security Config & `allowBackup="false"` |
| **iOS** | Build from source | iPhone & iPad with `PrivacyInfo.xcprivacy` and `ITSAppUsesNonExemptEncryption=false` (Xcode 26+ & CocoaPods) |

## Gallery

The pictures show the running app in Demo mode.

| Film page | Player |
| :---: | :---: |
| ![Film page of Sintel with a full-width still, Play and Other sources buttons and the director](screenshots/movie-desktop.webp) | ![Player with one row of controls: play, skip, time, quality, picture-in-picture and full screen](screenshots/player-desktop.webp) |

| Search | Consent before Cinema |
| :---: | :---: |
| ![Search page with one result, Sintel, on a wide card with its still](screenshots/search-desktop.webp) | ![Dialog that explains Cinema and asks for consent, with Stay in Demo and I understand, continue](screenshots/consent-desktop.webp) |

| Home | Film page | Player | Quality |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/home-mobile.webp" alt="Home on a phone: the film Spring with its still, and the shelf of open movies" width="200" /> | <img src="screenshots/movie-mobile.webp" alt="Film page of Sintel on a phone" width="200" /> | <img src="screenshots/player-mobile.webp" alt="Player on an upright phone with the controls below the picture" width="200" /> | <img src="screenshots/quality-mobile.webp" alt="Quality sheet in the player with 818p, 480p and 360p and their file sizes" width="200" /> |

## Set up

### Cinema mode

At runtime, click **Cinema** in the header switch, review and accept the consent dialog, and enter your backend URL (for example `http://192.168.1.50:8080`, `http://localhost:8080`, `http://nas.ts.net:8080`, or `https://cinema.example.com`). Plaintext `http://` is permitted only for private networks (loopback, RFC 1918, CGNAT/Tailscale, IPv6 ULA/link-local, `.local`, `.home.arpa`, `.lan`, `.internal`, `.ts.net`); public hosts require `https://`.

Optional compile-time defaults (never pass secrets — every `--dart-define` value is readable in the compiled binary):

```bash
# Pre-fill the default Cinema server URL (app still starts in Demo until consent)
flutter run --dart-define=API_BASE_URL=http://localhost:8080

# Or load from a local .env file (.env is git-ignored)
cp .env.example .env
flutter run --dart-define-from-file=.env
```

- On the Android emulator, the host machine is reachable at `http://10.0.2.2:8080`.
- The backend API contract is OpenAPI 3.1, Filmbuster API **`1.3.0`**: [`api/openapi.yaml`](api/openapi.yaml). Any server implementing this contract works with Cinema mode.

### Web builds

```bash
# Standalone Demo web bundle (Cinema switch explains how to self-host)
flutter build web --release

# Self-hosted web bundle served same-origin by your backend (WEB_ROOT)
flutter build web --release --dart-define=CINEMA_WEB=same-origin
```

### iOS (build from source)

Building needs Xcode 26+ and CocoaPods:

```bash
flutter pub get
cd ios && pod install && cd ..
flutter run -d <your-ios-device-or-simulator>
```

## Architecture

```mermaid
flowchart TD
  P["presentation/<br/>Screens, Adaptive Layouts, Cubits & PlayerBloc, Design System"] --> D["domain/<br/>Plain Dart Models & Repository Interfaces"]
  DA["data/<br/>BundledCatalog (Demo) & Dio API Services (Cinema)"] --> D
  C["core/<br/>Scoped get_it DI (base + mode), go_router, FailureMapper, Config"] --> P
  C --> DA
  C --> D
```

Dependencies point inward toward `domain/` and are enforced by automated tests in `test/architecture/` (layer imports, design-system literal budget, and single `PlaybackEngine` boundary around `media_kit`). Full directory map and conventions: [ARCHITECTURE.md](ARCHITECTURE.md).

## Tests and checks

```bash
tool/ci.sh                      # locked pub get, format check, analyze, unit/widget/architecture tests
tool/ci.sh --build-web          # the same, plus flutter build web --release
```

GitHub Actions runs `tool/ci.sh --build-web` on every pull request and push to `main` (`.github/workflows/ci.yml`), and verifies release tags via `.github/workflows/release.yml`.

## Known limitations

- **iOS** is build-from-source only. AirPlay video and Picture-in-Picture on iOS and macOS are not available yet.
- **Android emulator**: `libmpv` video frame rendering can show black frames on software/gfxstream emulators while audio/seek work; test video frames on a physical Android device.
- **There is no public server.** Cinema mode connects only to your own self-hosted backend.

## Releases

Tagged releases and verified web distribution bundles (with SHA-256 checksums) are published on [GitHub Releases](https://github.com/devleloper/filmbuster/releases). See [CHANGELOG.md](CHANGELOG.md) for version history.

## TMDB & JustWatch

This product uses TMDB and the TMDB APIs but is not endorsed, certified, or otherwise approved by TMDB.

Movie metadata, images, and watch-provider availability in Cinema mode come from [The Movie Database (TMDB)](https://www.themoviedb.org) (with watch availability data attributed to JustWatch). The app displays the required TMDB notice and logo on its About screen per the [TMDB API Terms of Use](https://www.themoviedb.org/api-terms-of-use). Forks must retain the notice and use only approved logos from [TMDB's logos and attribution page](https://www.themoviedb.org/about/logos-attribution), less prominent than the app's own logo.

## Open movies

The Demo catalogue streams these films by the Blender Foundation from their public hosts; the films are not bundled in this repository. Posters and backdrops in `assets/demo/images/` are derived from official stills.

| Film | License | Source |
| --- | --- | --- |
| Big Buck Bunny (2008) | CC BY 3.0 | <https://peach.blender.org/about/> |
| Elephants Dream (2006) | CC BY 2.5 | <https://orange.blender.org/> |
| Sintel (2010) | CC BY 3.0 | <https://durian.blender.org/about/> |
| Tears of Steel (2012) | CC BY 3.0 | <https://mango.blender.org/about/> |
| Cosmos Laundromat (2015) | CC BY 3.0 | <https://gooseberry.blender.org/about/> |
| Spring (2019) | CC BY 4.0 | <https://studio.blender.org/projects/spring/> |

Full credits are listed in [NOTICE](NOTICE) (section 6) and on the in-app About screen.

## Contributing, privacy, and security

- [PRIVACY.md](PRIVACY.md): zero-telemetry privacy policy.
- [CONTRIBUTING.md](CONTRIBUTING.md): setup, checks, commit, and pull request rules.
- [SECURITY.md](SECURITY.md): report vulnerabilities privately, never in a public issue.
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
- [CHANGELOG.md](CHANGELOG.md).

## License

The source code is licensed under the [MIT License](LICENSE), Copyright (c) 2026 devleloper.

Exception: the Filmbuster name, the Filmbuster logos, and the cassette image are trademarks of devleloper, all rights reserved, and are not covered by the MIT License. Forks and redistributed modified versions must replace them with their own name and logo.

Third-party material (Inter font, TMDB logo, native media libraries under the LGPL, open movies) keeps its own license: see [NOTICE](NOTICE).
