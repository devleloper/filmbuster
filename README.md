# Filmbuster

Filmbuster is a cross-platform movie catalogue and streaming client written in
Flutter. Every build includes two runtime modes that switch cleanly without
restarting or rebuilding the app:

- **Demo mode (default on first launch).** Works right after `git clone`, with
  no account, API key, or server. Reads a bundled offline catalogue of six open
  movies by the Blender Foundation and streams them directly from their public
  hosts.
- **Cinema mode.** Connects to your own self-hosted Filmbuster API v1.3.0
  backend over your private network (or HTTPS). Proxies real TMDB metadata and
  "Where to watch" links (JustWatch attribution), and lists authorized playback
  sources from your server (open movies, curated public-domain classics, and
  your personal self-hosted media library) as advertised by
  `/api/v1/capabilities`.

The client never embeds TMDB API keys, search indexers, or third-party media
catalogues. Switching to Cinema mode for the first time presents an explicit
consent dialog (EN/RU) confirming you will only access content you have the
right to view.

## Features

- **Runtime Demo ↔ Cinema switch** right next to the header logo, with isolated
  dependency scopes, caches, and automatic playback-session cleanup on switch.
- **Home, Search, Detail & Person pages**: popular, top-rated, and trending
  rows, Continue Watching rail, smart search ranking, playable sources sheet,
  and legal "Where to watch" streaming/rent/buy availability by region.
- **Playback**: [media_kit](https://pub.dev/packages/media_kit) on Android,
  iOS, and macOS; HTML5 `<video>` + HLS on the web; Direct Play, HLS fMP4,
  WebVTT subtitles, audio track & bitrate selection, resume positions,
  keyboard/D-pad controls, Picture-in-Picture (web & Android), and an
  experimental VR cinema mode on mobile devices.
- **Self-hosted server capabilities**: connects to your own Filmbuster server
  for TMDB metadata, regional Watch Providers, open movies, public-domain
  films, and your personal media library.
- **Localization**: English (`en`) and Russian (`ru`).
- **About screen**: server connection status, TMDB notice & logo, open-movie
  credits, and full open-source licenses of every bundled package.

## Platforms

- **Web**: standalone Demo build (`CINEMA_WEB=off`, default) or self-hosted
  same-origin Cinema build (`CINEMA_WEB=same-origin`, served by your backend's
  `WEB_ROOT`).
- **macOS**: native desktop app.
- **Android**: phones, tablets, and Android TV (D-pad / leanback), with HTTPS
  Network Security Config and `allowBackup="false"` for Google Play readiness.
- **iOS**: iPhone and iPad with `PrivacyInfo.xcprivacy` privacy manifest and
  export-compliance declaration (`ITSAppUsesNonExemptEncryption=false`) for App
  Store readiness.

## Quick start

Requirements: Flutter 3.47.x stable (Dart ^3.10). CI uses Flutter 3.47.9.

```bash
git clone https://github.com/devleloper/filmbuster.git
cd filmbuster
flutter pub get
flutter run                     # starts in Demo mode; no server or keys needed
```

### Cinema mode

At runtime, click **Cinema** in the header switch, review and accept the
consent notice, and enter your backend's URL (for example
`http://192.168.1.50:8080`, `http://localhost:8080`, `http://nas.ts.net:8080`,
or `https://cinema.example.com`). Plaintext `http://` is permitted only for
private networks (loopback, RFC 1918, CGNAT/Tailscale, IPv6 ULA/link-local,
`.local`, `.home.arpa`, `.lan`, `.internal`, `.ts.net`); public hosts require
`https://`.

Optional build-time defaults (never pass secrets — every `--dart-define` value
is readable in the compiled app):

```bash
# Pre-fill the default Cinema server URL (app still starts in Demo until consent)
flutter run --dart-define=API_BASE_URL=http://localhost:8080

# Or load from a local .env file (.env is ignored by git)
cp .env.example .env
flutter run --dart-define-from-file=.env
```

- On the Android emulator, the host machine is reachable at `http://10.0.2.2:8080`.
- The backend contract is OpenAPI 3.1, Filmbuster API version **1.3.0**:
  [`api/openapi.yaml`](api/openapi.yaml). Any server implementing this contract
  works with the client in Cinema mode.

### Web builds

```bash
# Standalone Demo web bundle (Cinema switch explains how to self-host)
flutter build web --release

# Self-hosted web bundle served same-origin by your backend (WEB_ROOT)
flutter build web --release --dart-define=CINEMA_WEB=same-origin
```

### iOS (build from source)

iOS is distributed as build-from-source for 1.0 (Xcode 16+ and CocoaPods
required):

```bash
flutter pub get
cd ios && pod install && cd ..
flutter run -d <your-ios-device-or-simulator>
```

## Architecture

Layers: `domain/` (models and repository interfaces, plain Dart) in the centre;
`data/` implements it, `presentation/` uses it, `core/` holds framework glue
and runtime mode scopes. Dependencies point inward only and are enforced by
automated architecture tests. State management with Bloc/Cubit, navigation with
go_router, scoped dependency injection with get_it, HTTP with dio. Rules,
directory map, and data flow: [ARCHITECTURE.md](ARCHITECTURE.md).

## Tests and checks

```bash
tool/ci.sh                      # locked pub get, format check, analyze, unit/widget/architecture tests
tool/ci.sh --build-web          # the same, plus flutter build web --release
```

CI runs `tool/ci.sh --build-web` on every pull request and on `main`
(`.github/workflows/ci.yml`). See [CONTRIBUTING.md](CONTRIBUTING.md).

## TMDB & JustWatch

This product uses TMDB and the TMDB APIs but is not endorsed, certified, or
otherwise approved by TMDB.

Movie metadata, images, and watch-provider availability in Cinema mode come
from [The Movie Database (TMDB)](https://www.themoviedb.org) (with watch
availability data attributed to JustWatch). The app shows the required TMDB
notice and logo on its About screen, as the
[TMDB API Terms of Use](https://www.themoviedb.org/api-terms-of-use) require.
Forks must keep the notice and use only the approved logos from
[TMDB's logos and attribution page](https://www.themoviedb.org/about/logos-attribution),
less prominent than the app's own logo.

## Open movies

The demo catalogue streams these films by the Blender Foundation from their
public hosts; the films are not part of this repository. Posters and backdrops
in `assets/demo/images/` are derived from the films' official stills.

| Film | License | Source |
| --- | --- | --- |
| Big Buck Bunny (2008) | CC BY 3.0 | <https://peach.blender.org/about/> |
| Elephants Dream (2006) | CC BY 2.5 | <https://orange.blender.org/> |
| Sintel (2010) | CC BY 3.0 | <https://durian.blender.org/about/> |
| Tears of Steel (2012) | CC BY 3.0 | <https://mango.blender.org/about/> |
| Cosmos Laundromat (2015) | CC BY 3.0 | <https://gooseberry.blender.org/about/> |
| Spring (2019) | CC BY 4.0 | <https://studio.blender.org/projects/spring/> |

Full credits are in [NOTICE](NOTICE) (section 7) and on the app's About
screen.

## Contributing, privacy, and security

- [PRIVACY.md](PRIVACY.md): zero-telemetry privacy policy (App Store & Google
  Play).
- [CONTRIBUTING.md](CONTRIBUTING.md): setup, checks, commit, and pull request
  rules.
- [SECURITY.md](SECURITY.md): report vulnerabilities privately, never in a
  public issue.
- [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
- [CHANGELOG.md](CHANGELOG.md).

## License

The source code is licensed under the [MIT License](LICENSE),
Copyright (c) 2026 devleloper.

Exception: the Filmbuster name, the Filmbuster logos, and the cassette image
are trademarks of devleloper, all rights reserved, and are not covered by the
MIT License. Forks and redistributed modified versions must replace them with
their own name and logo.

Third-party material (Poppins font, TMDB logo, native media libraries under
the LGPL, open movies) keeps its own license: see [NOTICE](NOTICE).
