#!/usr/bin/env bash
# Build the eight Lake projects without reusing or modifying their caches.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
project=$(cd "$here/../lean" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$project"
tar --exclude=.lake -cf - . | (cd "$work" && tar -xf -)
lean --version
for package in . fig12 fig12-15 nondestructive-read three-blind tape-cell two-cell tape; do
  (cd "$work/$package"; printf '\n== %s ==\n' "$package"; lake build)
done
