#!/bin/bash
# Moves ffmpeg-latest.yml to the newest FFmpeg release in BtbN/FFmpeg-Builds' newest month-end build (bump-ffmpeg.yml).
# Month-end builds stay published; the daily ones are deleted after a few weeks, so only those are pinned.
# Prints "version=<new> old=<old> kind=patch|minor|none" and edits the workflow when the build changed. Needs gh.
set -euo pipefail
wf=${1:-.github/workflows/ffmpeg-latest.yml}
month=$(date -u +%Y-%m)
release=$(gh api 'repos/BtbN/FFmpeg-Builds/releases?per_page=60' -q '.[].tag_name' \
  | grep -E '^autobuild-[0-9]{4}-[0-9]{2}-' | awk -v m="autobuild-$month" '$0 < m' | sort | tail -1)
[ -n "$release" ] || { echo "no month-end build found" >&2; exit 1; }
# the newest release branch's GPL Linux build: ffmpeg-n<version>-<describe>-linux64-gpl-<major.minor>.tar.xz
file=$(gh api "repos/BtbN/FFmpeg-Builds/releases/tags/$release" -q '.assets[].name' \
  | grep -E '^ffmpeg-n[0-9]+\.[0-9]+(\.[0-9]+)?-.*-linux64-gpl-[0-9]+\.[0-9]+\.tar\.xz$' | sort -V -t- -k5 | tail -1)
[ -n "$file" ] || { echo "no linux64-gpl release build in $release" >&2; exit 1; }
ver() { sed -E 's/^ffmpeg-n([0-9]+\.[0-9]+(\.[0-9]+)?)-.*/\1/' <<<"$1"; }
mm() { sed -E 's/^([0-9]+\.[0-9]+).*/\1/' <<<"$1"; }
old_file=$(sed -n 's/^  FFMPEG_FILE: //p' "$wf")
new=$(ver "$file"); old=$(ver "$old_file")
if [ "$file" = "$old_file" ]; then echo "version=$new old=$old kind=none"; exit 0; fi
sum=$(curl -fsSL --retry 3 "https://github.com/BtbN/FFmpeg-Builds/releases/download/$release/checksums.sha256" \
  | awk -v f="$file" '$2 == f || $2 == "*"f {print $1}')
[[ $sum =~ ^[0-9a-f]{64}$ ]] || { echo "no SHA-256 for $file in $release's checksums.sha256" >&2; exit 1; }
kind=minor; [ "$(mm "$new")" = "$(mm "$old")" ] && kind=patch
sed -i -E "s/^  FFMPEG_RELEASE: .*/  FFMPEG_RELEASE: $release/; s/^  FFMPEG_FILE: .*/  FFMPEG_FILE: $file/; s/^  FFMPEG_SHA256: .*/  FFMPEG_SHA256: $sum/" "$wf"
# the comments and the step name say the release branch (9.1): move them with it
[ "$kind" = patch ] || sed -i -E "s/\b$(mm "$old" | sed 's/\./\\./')\b/$(mm "$new")/g" "$wf"
echo "version=$new old=$old kind=$kind"
