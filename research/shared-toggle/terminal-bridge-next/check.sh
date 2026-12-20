#!/usr/bin/env bash
set -eu
export LEAN_PATH="${1:?pass research/shared-toggle absolute path}/signed-prefix:$1/fixed-neighbor:$1/minsky-cell-lean"
lean "$(dirname "$0")/HaltScan.lean"
