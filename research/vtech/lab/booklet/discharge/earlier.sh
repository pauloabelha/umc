#!/usr/bin/env bash
# Old receipts name contact coordinates down to the last floating-point bit.
# Replay their generating code in isolation, with the same locked packages.
set -euo pipefail
root=$(git rev-parse --show-toplevel)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git -C "$root" archive 69d10738c13dffd27cb54bfb67169461b91e8b01 src research package.json | tar -xC "$tmp"
ln -s "$root/node_modules" "$tmp/node_modules"
cd "$tmp/research/vtech/lab/booklet"
mkdir -p discharge
cp "$root/research/vtech/lab/booklet/discharge/diagnose.mjs" ./discharge/diagnose.mjs
if (( $# )); then
  node "$@"
  exit
fi
node compact-room/verify.mjs --replay
node joint-room/verify.mjs --replay
node separation/verify.mjs --screen
node connected/verify.mjs --replay
node joint-room/screen.mjs | cmp - joint-room/screen.jsonl
node joint-room/confluence-test.mjs all | cmp - joint-room/confluence.jsonl
node loop/test.mjs --replay
node discharge/diagnose.mjs | cmp - <(gzip -dc "$root/research/vtech/lab/booklet/discharge/jam.json.gz")
node connected/trial.mjs \
  '{"word":1,"count":2,"offset":-0.025,"delay":0.25,"verbose":true}' \
  '{"word":1,"count":2,"offset":0.025,"delay":-0.25,"verbose":true}' \
  '{"word":1,"count":2,"offset":0.025,"delay":0,"verbose":true}' \
  '{"word":1,"count":2,"offset":0.025,"delay":0.25,"verbose":true}' \
  | cmp - <(gzip -dc "$root/research/vtech/lab/booklet/discharge/signed.jsonl.gz" | sed -n '1,4p')
