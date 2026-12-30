"""One reusable component plate; content comes from the recursive interpreter."""
import json
import math
import subprocess
from functools import lru_cache
from html import escape
from io import BytesIO
from PIL import Image
from layout import *
import layout as L

@lru_cache(maxsize=1)
def catalogue():
    return json.loads(subprocess.check_output(['node','component_records.mjs'],cwd=HERE))

PHOTOS = {'simple-loop','direct-bit','direct-loop','direct-counter','direct-inc','direct-dec',
          'merge','barrel','magnetic','direct-shared','direct-decjz'}
TITLES = {'track':'Track','ramp':'Ramp','lift':'Lift','simple-loop':'Loop',
          'direct-bit':'Bit','direct-loop':'One-bit loop','direct-counter':'Two-bit loop',
          'direct-inc':'INC','direct-dec':'DEC','merge':'Merge','barrel':'Barrel',
          'magnetic':'Magnetic sorter','phase':'Two-meeting controller',
          'direct-shared':'Shared bit · one barrel','relay':'Shared bit · two barrels',
          'direct-decjz':'DECJZ','direct-bidirectional':'Shared INC / DEC','direct-fixed-counter':'Shared INC / DECJZ'}
SCOPES = {
    'direct-inc':'The two normal physical receivers map to Normal; B/left maps to Overflow.',
    'direct-dec':'The two normal physical receivers map to Normal; B/right maps to Underflow.',
    'simple-loop':'A closed loop has no public inlet or outlet after loading. Observe a lap at elevator.in.',
    'direct-loop':'The drop inlet admits the first marble. Each subsequent row describes one return, not a fresh drop.',
    'direct-counter':'Read the two poses at the same return point; the drop inlet admits the first marble only.',
    'barrel':'The row records a collection of emitted marbles, not their order. Same-material pairs are excluded.',
    'phase':'Open subsystem of the one-barrel Shared Bit. Fan-in at the barrel denotes the parent Merge network; the return inlet is supplied by the data path. The second row ends only after B is home, which may be later than the public exit of C. The complete trace below is executed in the parent.',
    'direct-shared':'Branch is S; Blind is L; the fixed outlet is Lexit (2).',
    'relay':'Same public contract as one barrel. No separate connected stock geometry is certified.',
    'direct-bidirectional':'Four rooms, paired copies of both digits. This design has modular DEC, not DECJZ.',
    'direct-fixed-counter':'Six rooms, paired digits and a restored control pair. All rows start at a ready boundary.',
}
def name(s,root):
    # Model identifiers, not inferred physical labels. Strip only the enclosing path.
    return s.removeprefix(root+'/').removeprefix(root+'.')

def diagram(r):
    root=r['id']; parts=r['parts']
    def quote(s): return json.dumps(str(s),ensure_ascii=False)
    lines=['digraph G {', 'graph [rankdir=TB, bgcolor="transparent", pad=0.12, nodesep=0.25, ranksep=0.4, splines=polyline, dpi=220];',
           'node [shape=box, style="rounded,filled", fillcolor="#EAF3EF", color="#245949", fontname="DejaVu Sans", fontsize=11, margin="0.08,0.055"];',
           'edge [color="#087562", fontcolor="#173731", fontname="DejaVu Sans", fontsize=9, arrowsize=0.6];']
    def boundary(kind, port):
        key=kind+':'+port
        lines.append(f'{quote(key)} [shape=oval, fillcolor="#FCEDE5", color="#B44021", label={quote(port)}];')
        return key
    if parts:
        for p in parts:
            tag=name(p['id'],root)
            lines.append(f'{quote(p["id"])} [label={quote(tag+"\n"+p["kind"])}];')
        for port in r['inputs']: boundary('in',port)
        for port in r['outputs']: boundary('out',port)
        def endpoint(s, side):
            node,port=s.split('.',1)
            if node==root:return ('in:' if side=='from' else 'out:')+port, ''
            assert node in {p['id'] for p in parts}, (root,s)
            return node,port
        for a,z in r['wires']:
            u,p=endpoint(a,'from');v,q=endpoint(z,'to')
            label=' / '.join(x for x in (p,q) if x)
            lines.append(f'{quote(u)} -> {quote(v)} [label={quote(label)}];')
    else:
        lines.append(f'{quote(root)} [label={quote(root+"\n"+r["kind"])}];')
        for port in r['inputs']:
            lines.append(f'{quote(boundary("in",port))} -> {quote(root)};')
        for port in r['outputs']:
            lines.append(f'{quote(root)} -> {quote(boundary("out",port))};')
    lines.append('}')
    png=subprocess.check_output(['dot','-Tpng'],input='\n'.join(lines).encode())
    im=Image.open(BytesIO(png)); return ImageReader(im),im.size

def polygon_plate(r,x,y,w,h):
    """Isometric painter's projection of the exact model faces, not new geometry."""
    az=math.radians(40); el=math.radians(29)
    def project(v):
        a,b,c=v
        return (math.cos(az)*a-math.sin(az)*c,
                -math.sin(el)*(math.sin(az)*a+math.cos(az)*c)-math.cos(el)*b,
                math.cos(el)*(math.sin(az)*a+math.cos(az)*c)-math.sin(el)*b)
    faces=[(f,[project(v) for v in f['vertices']]) for f in r['polys']]
    pts=[v for f,pp in faces for v in pp]
    lo=[min(p[i] for p in pts) for i in range(2)]
    hi=[max(p[i] for p in pts) for i in range(2)]
    scale=min((w-20)/(hi[0]-lo[0]),(h-27)/(hi[1]-lo[1]))
    def place(v):return (x+w/2+(v[0]-(lo[0]+hi[0])/2)*scale,y+h/2+(v[1]-(lo[1]+hi[1])/2)*scale)
    for f,pp in sorted(faces,key=lambda fp:sum(v[2] for v in fp[1])/len(fp[1]),reverse=True):
        xy=[place(v) for v in pp];p=L.c.beginPath();p.moveTo(xy[0][0],H-xy[0][1])
        for u,v in xy[1:]:p.lineTo(u,H-v)
        p.close()
        # Contrast adjacent faces with a fine seam, preserving source part color.
        L.c.setFillColor(HexColor(f['color']));L.c.setStrokeColor(HexColor('#E0E4DE'));L.c.setLineWidth(.12)
        L.c.drawPath(p,fill=1,stroke=1)
    for id,anchor in r.get('anchors',{}).items():
        u,v=place(project(anchor));text(u,v-13,id,11,'Code',ink,'mid')

def graph_plate(r):
    img,(iw,ih)=diagram(r)
    def paint(x,y):
        rect(x,y,A,488,sand)
        text(x+9,y+19,'WIRING · DIRECT CHILDREN',11,'Bold',pine)
        sw=min(A-16,452*iw/ih);sh=sw*ih/iw
        L.c.drawImage(img,x+(A-sw)/2,H-y-28-(452+sh)/2,sw,sh,mask='auto')
    return 488,paint


def plates(r,key):
    img,(iw,ih)=diagram(r)
    # Full width graph for complex components; no unreadable thumbnail.
    large=len(r['wires'])>10
    dual=len(r['wires'])<=3
    h=190 if dual or large else 442
    def paint(x,y):
        rect(x,y,A,h,sand)
        fw=A*.43 if dual else A
        text(x+8,y+15,'3D · UNPLACED PARTS' if key=='phase' else '3D · CANDIDATE MODEL',10.2,'Bold',pine)
        ph=h-31 if dual or large else 120
        if key in PHOTOS:
            photo(key,x+6,y+22,fw-12,ph)
        elif key=='phase':
            for i,p in enumerate(r['parts']):
                u=x+i*fw/len(r['parts'])
                subset={'polys':[f for f in r['polys'] if f['owner']==p['id']]}
                polygon_plate(subset,u+5,y+27,fw/len(r['parts'])-10,ph-18)
                text(u+fw/len(r['parts'])/2,y+ph+13,p['id']+' · '+p['kind'],9.8,'Bold',pine,'mid')
        elif r.get('polys'):
            polygon_plate(r,x+6,y+22,fw-12,ph)
        else:
            # A missing model is a finding, not a license to create a substitute.
            para('No separate physical placement is qualified. The diagram gives the actual logical connections.',fw-26,10.5,15,'Text',gray)[1](x+12,y+42)
        if large:return
        gx=x+fw+7 if dual else x+8
        gy=y+22 if dual else y+153
        gw=A-fw-15 if dual else A-16
        gh=h-31 if dual else h-162
        text(gx,gy-7,'WIRING · DIRECT CHILDREN',10.2,'Bold',pine)
        sw=min(gw,gh*iw/ih);sh=sw*ih/iw
        L.c.drawImage(img,gx+(gw-sw)/2,H-gy-(gh+sh)/2,sw,sh,mask='auto')
        if dual:rule(x+fw,y+5,x+fw,y+h-5)
    return h,paint

def emit(b,key):
    r=catalogue()[key]
    b.anchor('component-'+key)
    b.h('Component · '+TITLES[key])
    b.p(r.get('transition') or 'The declared local rule routes a marble through the named ports.')
    b.block(plates(r,key))
    if len(r['wires'])>10:b.block(graph_plate(r))
    ident='Leaf' if not r['parts'] else 'Composite'
    children=', '.join(name(p['id'],r['id'])+' ('+p['kind']+')' for p in r['parts']) or 'None'
    inputs=', '.join(r['inputs']) or 'None after loading'
    outputs=', '.join(r['outputs']) or 'None; observe a return'
    b.note('Composition and interface',f'<b>{ident}.</b> {escape(children)}<br/>'
           f'<b>Inlets:</b> {escape(inputs)}. <b>Outlets:</b> {escape(outputs)}.<br/>'
           f'<b>State:</b> {escape(r.get("state") or "No retained logical state.")}')
    b.h('Transition function')
    b.block(table(['State before','Arrival','State after','Emission / return'],r['rows'],
                  [1.05,1.24,1.2,1.7],rh=22,fs=10.5,mono=[0,2]))
    scope=SCOPES.get(key)
    if scope:b.p(scope)
    if key=='phase':
        b.block(table(['Contact','Marble B at','Marble C at','C rocker','H rocker','Data pose'],
                      r['trace'],[1,1.1,1.1,.82,.82,.95],rh=22,fs=10,mono=[3,4,5]))
    # A precise port list is always legible even when a compact diagram has crossings.
    if r['wires']:
        for start in range(0,len(r['wires']),12):
            rows=[[name(a,r['id']),name(z,r['id'])] for a,z in r['wires'][start:start+12]]
            b.block(table(['From socket','To socket'],rows,[1,1],rh=19,fs=10,mono=[0,1]))
    limit=r.get('limits')
    if limit:b.note('Geometry and readiness',escape(limit))
    if r.get('source'):b.sources([('Component '+TITLES[key],GIT+r['source'])])


def abstract_record(b,title,purpose,record,rows,scope):
    """Same visual/interface/table order for components without a physical placement."""
    b.h('Component · '+title)
    b.p(purpose)
    b.block(plates(record,'abstract'))
    children=', '.join(p['id']+' ('+p['kind']+')' for p in record['parts'])
    b.note('Composition and interface',
        '<b>Composite.</b> '+escape(children)+'<br/><b>Inlets:</b> '+escape(', '.join(record['inputs']))+
        '. <b>Outlets:</b> '+escape(', '.join(record['outputs']))+'.<br/><b>State:</b> '+escape(record['state']))
    b.h('Transition function')
    b.block(table(['State before','Arrival','State after','Emission / return'],rows,
        [1.2,1.2,1.2,1.4],rh=23,fs=10.2))
    b.p(scope)


def program_record(b,data):
    # Parse the exact Marbly listing already executed by programs.mjs.
    d=data['bit']; parts=[]; wires=[['program.start','I0.in']]
    for line in d['assembly'].splitlines():
        label,op=line.split(': ',1); ins=op.split()
        parts.append({'id':label,'kind':ins[0]})
        if ins[0]=='HALT':wires.append([label+'.out','program.halt'])
        elif ins[0]=='TGL':
            dest=op.split(', ')[1:]
            wires.extend([[label+'.old'+str(i),target+'.in'] for i,target in enumerate(dest)])
        else:raise ValueError('Unexpected example instruction '+op)
    before=d['initial'];rows=[]
    for step in d['steps']:
        nxt='halt' if step['halt'] else 'I'+str(step['next'])
        rows.append([format(before,'02b'),'I'+str(step['pc'])+' · C',format(step['data'],'02b'),nxt])
        before=step['data']
    assert before==d['final']
    abstract_record(b,'Program (flip and halt)','The instruction sequence defines a reusable component with the program and store retained.',
        {'id':'program','parts':parts,'wires':wires,'inputs':['start'],'outputs':['halt'],
         'state':'Loaded instructions, current location and data word (frame, x).'},
        rows,'Instruction-level wiring from the actual compiled listing. The table is one complete executed input, not an exhaustive trace of all room contacts. The compiler expands each instruction into the UMC network; a connected physical processor is not qualified.')


def universal_record(b):
    # Symbolic cell-boundary graph of Direct.board M, not a claimed finite hardware layout.
    # The two move cases and halt are exactly the public transaction in Direct.lean.
    parts=[{'id':'Cell i−1','kind':'Tape cell'},{'id':'Cell i','kind':'Tape cell'},{'id':'Cell i+1','kind':'Tape cell'}]
    record={'id':'line','parts':parts,'inputs':['entry'],'outputs':['halt'],
       'wires':[['line.entry','Cell i.state'],['Cell i.left','Cell i−1.state'],['Cell i.right','Cell i+1.state'],
                ['Cell i−1.right','Cell i.state'],['Cell i+1.left','Cell i.state'],['Cell i.halt','line.halt']],
       'state':'Entire tape t, head address i, finite control q; auxiliary state restored at boundaries.'}
    rows=[['(t, i, q)','Rule: write b, L','(t[i:=b], i−1, q′)','Cell i−1'],
          ['(t, i, q)','Rule: write b, R','(t[i:=b], i+1, q′)','Cell i+1'],
          ['(t, i, q)','Rule: halt','(t, i, q)','Halt (i, q)']]
    abstract_record(b,'Universal machine (direct family)',
        'A finite cell design repeated at every address implements a binary tape-machine instruction.',
        record,rows,'The figure shows the repeated cell interface, not the complete internal switch wiring. The general transition law is the content of Direct.one and Direct.last; Direct.terminal_exact proves the terminal correspondence. The fixed interpreter below uses the same principle with a single fixed table. No finite tape is universal without extensible storage, and all mechanical claims remain conditional on the component contracts.')
