#!/bin/bash
set -euo pipefail
d=$1; l=$2; f=$3
p=arith-projection.json
lean --run CheckArithProjection.lean "$d" "$l" "$p" "$f"
python3 - "$p" "$d" <<'PY'
import json,sys
from pathlib import Path
p=json.load(open(sys.argv[1]));p['add']['next'][0]=-2
Path('/tmp/arith-invalid-return.json').write_text(json.dumps(p))
p=json.load(open(sys.argv[1]));p['out'][0]=p['out'][1]
Path('/tmp/arith-invalid-flag.json').write_text(json.dumps(p))
d=json.load(open(sys.argv[2]));d['wire'][0]=-2 if d['wire'][0]!=-2 else -3
Path('/tmp/arith-invalid-wire.json').write_text(json.dumps(d))
PY
if lean --run CheckArithProjection.lean "$d" "$l" /tmp/arith-invalid-return.json "$f"; then echo 'wrong caller continuation accepted'; exit 1; fi
if lean --run CheckArithProjection.lean "$d" "$l" /tmp/arith-invalid-flag.json "$f"; then echo 'collapsed flags accepted'; exit 1; fi
if lean --run CheckArithProjection.lean /tmp/arith-invalid-wire.json "$l" "$p" "$f"; then echo 'corrupted wire accepted'; exit 1; fi
echo 'Arith structural audit: all three deliberate corruptions rejected.'
