from pathlib import Path
import sys
src=Path(sys.argv[1]).read_text()
def replace(a,b):
    global src
    assert src.count(a)==1, a
    src=src.replace(a,b)
replace('function trial(hz,lanes,cut){','function trial(hz,lanes,cut,first=0){')
replace('docks=[], moving=[]','docks=[], moving=[], feeds=[], lower=[]')
replace('   const floor=cub', '''   feeds.push(w.createCollider(cub(.023,.003,.040,x,-.011,-.090).setSensor(cut)));
   for(const s of [-1,1])lower.push(w.createCollider(cub(.002,.024,.04,x+s*.021,.014,-.090)));
   const floor=cub''')
replace('spawn=[1,1+Math.round(delay*hz)]','spawn=[1+Math.round(first*hz),1+Math.round(delay*hz)]')
replace('setTranslation(x,0,0)', 'setTranslation(x,.004,-.085)')
replace('row:{lane,escape:null','row:{lane,feed:null,carrier:null,escape:null')
replace('for(const d of docks)', 'for(const d of [...docks,...feeds,...lower])')
replace('d:docks.indexOf(d)','d:[...docks,...feeds,...lower].indexOf(d)')
replace('    if(!row.release', '''    if(!row.feed)w.contactPair(collider,feeds[row.lane+1],(m)=>{
      if(m.numContacts()>0)row.feed=sample();
    });
    if(!row.carrier)w.contactPair(collider,moving[(row.lane+1)*4],(m)=>{
      if(m.numContacts()>0)row.carrier=sample();
    });
    if(!row.release''')
# Restrict early escape to after contact with the tray. The staged entry is
# intentionally outside the tray. Accept a release only after tray contact.
replace("if(!row.release && phase<2.4","if(row.carrier && !row.release && phase<2.4")
replace("if(phase>2.4 && p.z<-.035", "if(row.carrier && phase>2.4 && p.z<-.035")
replace('return {hz,lanes,cut,overlap','return {hz,lanes,cut,first,overlap')
replace(' cases.push(trial(hz,[],false));',''' cases.push(trial(hz,[],false));
 for(const phase of [.55,4.60])cases.push(trial(hz,[0],false,phase));''')
print(src,end='')
