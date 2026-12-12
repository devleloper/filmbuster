#!/usr/bin/env bash
# Prints the CHANGELOG.md section of a released version, without its heading,
# for use as GitHub Release notes.
#
# Usage: tool/release_notes.sh <X.Y.Z>
#
# Fails when the section is missing, has no release date
# (`## [X.Y.Z] - YYYY-MM-DD`) or is empty.
set -euo pipefail

usage() {
  sed -n '5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

if [[ $# -ne 1 || ! "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  usage >&2
  exit 2
fi
version="$1"
changelog="$(dirname "${BASH_SOURCE[0]}")/../CHANGELOG.md"

heading="$(grep -m1 -F -- "## [${version}]" "$changelog" || true)"
if [[ ! "$heading" =~ ^##\ \[${version//./\\.}\]\ -\ [0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "release_notes.sh: CHANGELOG.md has no dated heading '## [${version}] - YYYY-MM-DD'" >&2
  exit 1
fi

# The section ends at the next heading of the same level or at the link
# definitions at the bottom of the file. Blank lines around it are dropped.
notes="$(awk -v heading="$heading" '
  $0 == heading { inside = 1; next }
  inside && (/^## / || /^\[[^]]+\]: /) { exit }
  inside { print }
' "$changelog")"
notes="$(printf '%s\n' "$notes" | sed -e '/./,$!d')"

if [[ -z "$notes" ]]; then
  echo "release_notes.sh: the CHANGELOG.md section of ${version} is empty" >&2
  exit 1
fi
printf '%s\n' "$notes"
