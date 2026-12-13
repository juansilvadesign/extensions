#!/usr/bin/env bash
# Builds and signs the Firefox versions of our extensions on AMO as UNLISTED (self-distributed:
# signed .xpi, no public listing). Credentials come from extensions/.env (gitignored):
#   JWT_ISSUER=user:...   JWT_SECRET=...   (https://addons.mozilla.org/developers/addon/api/key/)
#
#   bash knowledge/projects/extensions/sign-firefox.sh                 # all three
#   bash knowledge/projects/extensions/sign-firefox.sh twitter-video-downloader
#
# Signed files land in <repo>/dist/signed/*.xpi. AMO signs each version only once:
# bump "version" in extension/manifest.json before signing again.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
projects="$(dirname "$here")"
env_file="$here/.env"
[[ -f "$env_file" ]] || { echo "missing $env_file" >&2; exit 1; }

# Read the two keys without sourcing the file (nothing else in it gets executed).
read_key() { grep -E "^$1=" "$env_file" | tail -n1 | cut -d= -f2- | sed -e 's/^["'\'']//' -e 's/["'\'']$//'; }
export WEB_EXT_API_KEY="$(read_key JWT_ISSUER)"
export WEB_EXT_API_SECRET="$(read_key JWT_SECRET)"
[[ -n "$WEB_EXT_API_KEY" && -n "$WEB_EXT_API_SECRET" ]] || { echo "JWT_ISSUER / JWT_SECRET empty in $env_file" >&2; exit 1; }

repos=("$@")
[[ ${#repos[@]} -gt 0 ]] || repos=(instagram-figma-moodboard one-click-video-downloader twitter-video-downloader)

for repo in "${repos[@]}"; do
  dir="$projects/$repo"
  echo "== $repo"
  (cd "$dir" \
    && node scripts/build-firefox.mjs \
    && npx --yes web-ext lint -s dist/firefox \
    && npx --yes web-ext sign -s dist/firefox -a dist/signed --channel unlisted)
done
