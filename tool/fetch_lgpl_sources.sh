#!/usr/bin/env bash
# Downloads the source archives of the LGPL components that media_kit bundles
# into the Android, iOS and macOS builds, exactly as listed in NOTICE,
# section 3, checks each against its pinned SHA-256 and writes the checksums
# to SHA256SUMS-lgpl-sources.txt.
#
# Usage: tool/fetch_lgpl_sources.sh <directory>
#   <directory>  created when missing; must be empty, so that it holds
#                nothing but the archives and the checksum file.
#
# Keep the list below in sync with NOTICE whenever a media_kit_libs_*
# version in pubspec.lock changes. Upstream tags can move, so a new archive
# is pinned by the SHA-256 of a download checked against its upstream source.
set -euo pipefail

usage() {
  sed -n '7,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

if [[ $# -ne 1 || "$1" == -* ]]; then
  usage >&2
  exit 2
fi

readonly SUMS_FILE=SHA256SUMS-lgpl-sources.txt

# file name|SHA-256|URL
readonly ARCHIVES=(
  # Android: media_kit_libs_android_video 1.3.8, libmpv-android-video-build v1.1.7
  "mpv-78d43740f52db817d98bcf24fb30a76ab6fa13ff.tar.gz|678889728708141e97d283b2a7ef9953aa3102127a4c2aacefaf1adcb211915d|https://github.com/mpv-player/mpv/archive/78d43740f52db817d98bcf24fb30a76ab6fa13ff.tar.gz"
  "FFmpeg-n6.0.tar.gz|9a1fa94608300e835bf89bdfcd7d77deceba67bff3494f609816f84bd69a459e|https://github.com/FFmpeg/FFmpeg/archive/refs/tags/n6.0.tar.gz"
  "fribidi-1.0.12.tar.gz|2e9e859876571f03567ac91e5ed3b5308791f31cda083408c2b60fa1fe00a39d|https://github.com/fribidi/fribidi/archive/refs/tags/v1.0.12.tar.gz"
  "libmpv-android-video-build-v1.1.7.tar.gz|6624ea32232f7a8d6d07ab7a7bc7b42c16f85fc50c4e3ecfd174b52636d9252a|https://github.com/media-kit/libmpv-android-video-build/archive/refs/tags/v1.1.7.tar.gz"
  # iOS and macOS: media_kit_libs_{ios,macos}_video 1.1.4, libmpv-darwin-build v0.6.0
  "mpv-0.36.0.tar.gz|29abc44f8ebee013bb2f9fe14d80b30db19b534c679056e4851ceadf5a5e8bf6|https://github.com/mpv-player/mpv/archive/refs/tags/v0.36.0.tar.gz"
  "ffmpeg-6.0.tar.xz|57be87c22d9b49c112b6d24bc67d42508660e6b718b3db89c44e47e289137082|https://ffmpeg.org/releases/ffmpeg-6.0.tar.xz"
  "fribidi-1.0.13.tar.xz|7fa16c80c81bd622f7b198d31356da139cc318a63fc7761217af4130903f54a2|https://github.com/fribidi/fribidi/releases/download/v1.0.13/fribidi-1.0.13.tar.xz"
  "uchardet-0.0.8.tar.xz|e97a60cfc00a1c147a674b097bb1422abd9fa78a2d9ce3f3fdcc2e78a34ac5f0|https://www.freedesktop.org/software/uchardet/releases/uchardet-0.0.8.tar.xz"
  "libmpv-darwin-build-v0.6.0.tar.gz|afade6a15e001700c6d92860bb33eba43020450001e7464595717ab9a222d28a|https://github.com/media-kit/libmpv-darwin-build/archive/refs/tags/v0.6.0.tar.gz"
)

dir="$1"
mkdir -p "$dir"
if [[ -n "$(ls -A "$dir")" ]]; then
  echo "fetch_lgpl_sources.sh: $dir is not empty" >&2
  exit 1
fi
cd "$dir"

names=()
for entry in "${ARCHIVES[@]}"; do
  IFS='|' read -r name sha256 url <<<"$entry"
  printf '==> %s\n' "$name"
  curl --fail --silent --show-error --location --proto '=https' --retry 3 \
    --output "$name" "$url"
  if ! printf '%s  %s\n' "$sha256" "$name" | shasum -a 256 --check --status -; then
    rm -f -- "$name"
    echo "fetch_lgpl_sources.sh: $name does not match its pinned SHA-256" >&2
    exit 1
  fi
  names+=("$name")
done

shasum -a 256 -- "${names[@]}" >"$SUMS_FILE"
printf '\n==> %d archives and %s in %s\n' "${#names[@]}" "$SUMS_FILE" "$PWD"
