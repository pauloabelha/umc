#!/usr/bin/env python3
"""Generate deliberately invalid copies; never edit the original artifacts."""
import json,sys
from pathlib import Path
d=Path(sys.argv[1])
def load(name): return json.loads((d/(name+'.json')).read_text())
def dump(name,obj): (d/(name+'.json')).write_text(json.dumps(obj,separators=(',',':')))
l=load('layout');l['regBases']['A'][0]=l['regBases']['B'][0];dump('reject-layout-alias',l)
l=load('layout');l['rom'].pop(0);dump('reject-layout-missing',l)
l=load('layout');l['template'][l['regBases']['A'][0]]=1;dump('reject-layout-template',l)
l=load('layout');r=load('receipt56');l['template'][32]=1;r['initial'][32]=r['expected'][32]=1
dump('reject-phantom-marker-layout',l);dump('reject-phantom-marker-receipt',r)
c=load('circuit');c['entries'][4]=c['entries'][5];dump('reject-entry',c)
r=load('receipt4');r['events'][0]['old']=1-r['events'][0]['old'];dump('reject-event',r)
c=load('circuit');r=load('receipt7');e=r['events'][-1];c['wire'][3*e['site']+e['outlet']]=-3;dump('reject-branch-wire',c)
r=load('receipt4');r['expected'][32]=1-r['expected'][32];dump('reject-final',r)
dump('reject-empty',[]);rs=load('receipts');rs[0]['initial'][0]=1-rs[0]['initial'][0];dump('reject-init',rs)
rs=load('receipts');rs[-1]['finish']=-3;dump('reject-terminal',rs)
