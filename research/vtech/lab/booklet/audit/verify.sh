#!/usr/bin/env bash
# Node 24, Lean 4.24.0 and gzip. No in-place receipt updates.
set -euo pipefail
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

node test-leaf-net.mjs > "$tmp/room.json"
node test-boards.mjs > "$tmp/boards.json"
node test-crossings.mjs > "$tmp/crossings.json"
node test-mixed.mjs > "$tmp/mixed.json"

for item in room crossings; do
  gzip -dc "evidence/$item.json.gz" | cmp - "$tmp/$item.json"
done
cmp evidence/mixed.json "$tmp/mixed.json"
# The platform triple in the Lean version banner can vary.
node --input-type=module - "$tmp/boards.json" <<'JS'
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
function audit(path) {
  const {version,...rest} = JSON.parse(readFileSync(path));
  assert.match(version,/version 4\.24\.0,/);
  return rest;
}
assert.deepEqual(audit('evidence/boards.json'),audit(process.argv[2]));
JS
echo "Verified room, board, crossing and mixed-call receipts."
