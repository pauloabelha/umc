#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sha256sum -c sources.sha256
node probes.mjs | cmp probes.csv -
bash measure.sh | python3 audit.py | cmp summary.json -
bash measure.sh rolling.mjs | python3 audit.py --rolling | cmp rolling.json -
echo "Reproduced both feed experiments, controls and preliminary probes."
