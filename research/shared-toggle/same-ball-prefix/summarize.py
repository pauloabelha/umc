import json, sys
d = json.load(sys.stdin)
rows = []
for e, a in zip(d['entries'], d['diagnostics'], strict=True):
    rows.append(dict(arm=e['arm'], firstDifferenceTick=a['firstDifferenceTick'],
                     secondCrestTick=round(e['secondOut']['time']*960) if e['secondOut'] else None,
                     thirdCrest=bool(e['thirdOut']), pairs=a['firstPairs']))
print(json.dumps(rows, sort_keys=True, indent=2))
