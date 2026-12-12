# Privacy Policy

Effective date: 2026-12-12

Filmbuster is an open-source movie catalogue and streaming client built with
privacy by default.

## Summary

- **No telemetry, analytics, or advertising.** Filmbuster does not include
  analytics SDKs, ad networks, crash reporting services, or user tracking.
- **No developer servers.** The developer of Filmbuster does not receive,
  collect, store, or sell your personal data, viewing history, or search
  queries.
- **No accounts required.** The app starts in Demo mode offline without signing
  in.

## Data Stored on Your Device

Filmbuster stores only minimal app preferences locally on your device using the
operating system's standard preferences storage:

- Active mode (`Demo` or `Cinema`)
- Cinema mode consent acknowledgement version
- Optional self-hosted server URL (only if you configure Cinema mode)
- Local playback resume positions (isolated per mode)

Uninstalling the app removes this local data. On Android, cloud auto-backup is
disabled (`android:allowBackup="false"`).

## Network Connections

Filmbuster only connects to external hosts in the following cases:

1. **Open movies (Demo mode & Cinema mode).** Playing bundled open movies
   streams video directly from the Blender Foundation's public media hosts,
   which receive standard HTTP connection metadata (such as your device's IP
   address).
2. **Self-hosted Cinema server (optional).** If you explicitly accept the
   Cinema mode notice and enter your own server's address, the app sends
   catalogue, search, watch-provider, and playback requests to the server you
   chose. That server sees your requests and your device's network address.
   Public servers require HTTPS; plaintext HTTP is restricted to local/private
   networks.
3. **TMDB images and metadata (Cinema mode).** Your self-hosted server queries
   The Movie Database (TMDB) for movie metadata and Watch Provider availability
   (with availability data attributed to JustWatch). Movie posters and cast
   photos load directly from TMDB's image CDN (`image.tmdb.org`), which sees
   your device's IP address when loading images.
4. **External links.** Tapping trailers, TMDB watch-provider pages, or license
   credits opens the corresponding `https://` URL in your system browser.

## Device Permissions

- **Local Network (iOS):** Requested only when connecting to a self-hosted
  Cinema server on your home network.
- **Camera & Motion Sensors (optional):** Used only on-device if you enable
  experimental VR Cinema mode (motion sensors for head tracking; camera for
  optional Spatial Scene passthrough). Camera frames and sensor readings are
  processed strictly in memory on the device and are never recorded, stored, or
  transmitted.

## Diagnostic Logs

Release builds do not send logs anywhere. Recent diagnostic lines are kept only
in an in-memory ring buffer on the device (with URL query strings and user
credentials redacted) so you can inspect or copy them manually from the About
screen if you choose to report an issue.

## Children's Privacy

Filmbuster does not knowingly collect personal information from anyone,
including children.

## Changes to This Policy

Updates to this Privacy Policy will be published in this repository alongside
each release.

## Contact

Questions or privacy inquiries can be opened via the project repository:
<https://github.com/devleloper/filmbuster>.
