from pathlib import Path
import sys
src=Path(sys.argv[1]).read_text()
def replace(a,b):
    global src
    assert src.count(a)==1,a
    src=src.replace(a,b)
replace("first=0){","first=0,stopCut=false){")
replace("moving.push(w.createCollider(cub(...b),car));",
        "moving.push(w.createCollider(cub(...b).setSensor(stopCut&&b[5]===.104),car));")
replace("row:{lane,feed:null","previous:null,row:{lane,readOnly:{entry:null,lost:null},feed:null")
replace("for(const {ball,collider,row,x} of records){",
        "for(const record of records){\n    const {ball,collider,row,x}=record;")
replace("    if(row.carrier && !row.release",
'''    const state=row.readOnly;
    if(!state.entry && row.carrier && record.previous!==null &&
       record.previous<0 && p.z>=0 && v.z>0 && Math.abs(dx)<.025 &&
       p.y>h-.004 && p.y<h+.028)state.entry=sample();
    if(state.entry && !row.release && !state.lost &&
       (Math.abs(dx)>.025 || p.z>.116 || (phase<2.4 &&
        ((p.z<-.035 && v.z<0)||p.y<h-.045))))state.lost=sample();
    record.previous=p.z;
    if(row.carrier && !row.release''')
replace("const cases=[];","const cases=[];\nconst cuts=process.argv[3]==='stop-cuts';")
replace(" cases.push(trial(hz,[],false));"," if(cuts){ cases.push(trial(hz,[0],false,0,true)); continue; }\n cases.push(trial(hz,[],false));")
print(src,end='')
