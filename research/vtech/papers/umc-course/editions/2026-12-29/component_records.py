"""One reusable component plate; content comes from the recursive interpreter."""
import json
from collections import Counter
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
    'barrel':'out: B, C denotes two distinct emissions at the same outlet, with no implied order. Same-material pairs are excluded.',
    'phase':'Open subsystem of the one-barrel Shared Bit. Fan-in at the barrel denotes the parent Merge network; the return inlet is supplied by the data path. The second row ends only after B is home, which may be later than the public exit of C. The complete trace below is executed in the parent.',
    'direct-shared':'Branch is S; Blind is L; the fixed outlet is Lexit (2).',
    'relay':'Same public contract as one barrel. No separate connected stock geometry is certified.',
    'direct-bidirectional':'Four Shared Bits, paired copies of both digits. This design has modular DEC, not DECJZ.',
    'direct-fixed-counter':'Six Shared Bits, paired digits and a restored control pair. All rows start at a ready boundary.',
}
def name(s,root):
    # Model identifiers, not inferred physical labels. Strip only the enclosing path.
    return s.removeprefix(root+'/').removeprefix(root+'.')

# Edges encode height; component contours encode recursive structure.
UP='#B73531'
DOWN='#22834D'
LEVEL='#2566A0'
OPEN='#7B807F'
LEAF='#22834D'
COMPOSITE='#91653F'
COLORS={'up':UP,'down':DOWN,'level':LEVEL,'open':OPEN}
SYMBOLS={'up':'T↑','down':'T↓','level':'T→','open':'T?'}
def display_name(s,r):
    n=name(s,r['id'])
    aliases=r.get('aliases',{})
    if n in aliases:return aliases[n]
    for key,alias in aliases.items():
        if n.startswith(key+'.'):return alias+n[len(key):]
    return n

def projected(r):
    return r.get('display') or {'parts':r['parts'],'routes':[
        {'from':a,'to':z,'path':[],'direction':'open'} for a,z in r['wires']]}

def diagram(r):
    root=r['id']; view=projected(r);parts=view['parts']
    def quote(s): return json.dumps(str(s),ensure_ascii=False)
    lines=['digraph G {','graph [rankdir=TB, bgcolor="transparent", pad=0.12, nodesep=0.29, ranksep=0.43, splines=polyline, dpi=220];',
           'node [shape=box, style="rounded,filled", fillcolor="#FFFFFF", color="#22834D", penwidth=1.6, fontname="DejaVu Sans", fontsize=12, margin="0.08,0.055"];',
           'edge [color="#7B807F", fontcolor="#173731", fontname="DejaVu Sans", fontsize=9, arrowsize=0.6, penwidth=1.6];']
    def boundary(kind, port):
        key=kind+':'+port
        lines.append(f'{quote(key)} [shape=oval, fillcolor="#F5F4EE", color="{OPEN}", penwidth=.85, label={quote(port)}];')
        return key
    def box(id,p):
        tag=display_name(id,r)
        # The first line is always the stable instance ID; the second is its role.
        label=SYMBOLS[p['track']]+' · Lift' if p.get('track') else tag+"\n"+p['kind']
        contour=LEAF if p.get('leaf',False) else COMPOSITE
        lines.append(f'{quote(id)} [color="{contour}", label={quote(label)}];')
    def edge(u,v,direction,label='',track=False):
        color=COLORS[direction]
        label=(SYMBOLS[direction]+'  ' if track else '')+label
        style='dashed' if direction=='open' else 'solid'
        lines.append(f'{quote(u)} -> {quote(v)} [label={quote(label)}, color="{color}", fontcolor="{color}", style={style}];')
    if r.get('track') and not parts:
        u=boundary('in',r['inputs'][0]);v=boundary('out',r['outputs'][0])
        edge(u,v,r['track'],track=True)
    elif parts:
        for p in parts:box(p['id'],p)
        for port in r['inputs']: boundary('in',port)
        for port in r['outputs']: boundary('out',port)
        def endpoint(s, side):
            node,port=s.split('.',1)
            if node==root:return ('in:' if side=='from' else 'out:')+port,''
            assert node in {p['id'] for p in parts}, (root,s)
            return node,port
        for route in view['routes']:
            u,p=endpoint(route['from'],'from');v,q=endpoint(route['to'],'to')
            label='/'.join(x for x in (p,q) if x)
            edge(u,v,route['direction'],label,bool(route['path']))
    else:
        box(root,{'kind':r['kind'],'leaf':True})
        for port in r['inputs']:edge(boundary("in",port),root,'open')
        for port in r['outputs']:edge(root,boundary("out",port),'open')
    lines.append('}')
    png=subprocess.check_output(['dot','-Tpng'],input='\n'.join(lines).encode())
    im=Image.open(BytesIO(png)); return ImageReader(im),im.size

def legend(x,y,w):
    # A short universal legend. Semantic trace palettes elsewhere name marbles,
    # but the wiring palette always means physical elevation and hierarchy.
    for i,(symbol,colour) in enumerate([('↑',UP),('↓',DOWN),('→',LEVEL),('?',OPEN)]):
        text(x+(i+.5)*w/4,y,symbol,10.8,'Code',colour,'mid')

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
        text(x+9,y+19,'WIRING · COMPONENTS',11,'Bold',pine)
        sw=min(A-16,452*iw/ih);sh=sw*ih/iw
        L.c.drawImage(img,x+(A-sw)/2,H-y-28-(452+sh)/2,sw,sh,mask='auto')
    return 488,paint


def plates(r,key):
    img,(iw,ih)=diagram(r)
    # Full width graph for complex components; no unreadable thumbnail.
    large=len(projected(r)['routes'])>10
    dual=len(projected(r)['routes'])<=3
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
        text(gx,gy-7,'WIRING · COMPONENTS',10.2,'Bold',pine)
        sw=min(gw,gh*iw/ih);sh=sw*ih/iw
        L.c.drawImage(img,gx+(gw-sw)/2,H-gy-(gh+sh)/2,sw,sh,mask='auto')
        if dual:rule(x+fw,y+5,x+fw,y+h-5)
    return h,paint

# Declared polymorphic semantic protocols. Every compressed case is checked
# by re-expanding M to B and C and comparing the original executed records.
# No material-sensitive or restricted-role protocol is in this set.
POLYMORPHIC={'track','ramp','lift','simple-loop','direct-bit','direct-loop',
             'direct-counter','direct-inc','direct-dec','merge'}

def marble_cases(cases,key):
    if key not in POLYMORPHIC:return cases
    def replace(case,material):
        return {**case,'arrivals':[[p,material] for p,_ in case['arrivals']],
                'exits':[[p,material] for p,_ in case['exits']]}
    def signature(c):return json.dumps(c,sort_keys=True,ensure_ascii=False)
    compressed={}
    for c in cases:
        assert len(c['arrivals'])==len(c['exits'])==1,(key,c)
        material=c['arrivals'][0][1]
        assert material in ('B','C') and c['exits'][0][1]==material,(key,c)
        m=replace(c,'M')
        compressed.setdefault(signature(m),m)
    expanded=[replace(c,t) for c in compressed.values() for t in ('B','C')]
    assert Counter(map(signature,expanded))==Counter(map(signature,cases)),key
    return list(compressed.values())


def outlet_cell(case):
    """A named destination and marble type, or a list of emissions.

    Marble types are fungible; repeated symbols preserve multiplicity.
    Compare the decoded multiset of port and type pairs.
    """
    exits=case['exits']
    if not exits:
        cell='—'
    else:
        cell='; '.join(port+': '+', '.join(sorted(t for p,t in exits if p==port))
                       for port in dict.fromkeys(p for p,_ in exits))
    if cell=='—':
        decoded=[]
    else:
        decoded=[[port,t] for segment in cell.split('; ')
                 for port,tokens in [segment.split(': ',1)] for t in tokens.split(', ')]
    assert Counter(map(tuple,decoded))==Counter(map(tuple,exits)),case
    return cell


def component_table(r,key):
    # The live interpreter supplies distinct marbles at each named port;
    # the table never substitutes an arithmetic or one-hot encoding.
    cases=[c for c in r['cases'] if not c.get('error') and c['arrivals']]
    assert cases and all(len(c['arrivals'])==1 for c in cases),(key,cases)
    # A closed loop observes a named return rather than a public outlet.
    cases=[{**c,'exits':[['return (obs.)',c['arrivals'][0][1]]] if c.get('lap') else c['exits']} for c in cases]
    cases=marble_cases(cases,key)
    ports_in=r['inputs'] or list(dict.fromkeys(p for c in cases for p,_ in c['arrivals']))
    inlet=[(port,['']) for port in ports_in];outlet=[('Port : marble',[''])]
    if key=='barrel':
        fields=['Held']
        values=lambda s:['—' if s=='empty' else s]
    elif key in ('direct-counter','direct-inc','direct-dec','direct-decjz','direct-bidirectional','direct-fixed-counter'):
        fields=['B','A'];values=lambda s:list(s)
    elif key in ('direct-bit','direct-loop','direct-shared','relay'):
        fields=['Pose'];values=lambda s:[s]
    elif key=='phase':
        fields=['Phase'];values=lambda s:[s]
    else:
        fields=['No memory'];values=lambda s:['—']
    st=[(f,['']) for f in fields]
    def port_values(case,which,ports):
        return [', '.join(sorted(t for p,t in case[which] if p==port)) for port,_ in ports]
    rows=[port_values(c,'arrivals',inlet)+values(c['before'])+values(c['after'])+[outlet_cell(c)] for c in cases]
    return transition_grid([('Inlets',inlet),('State before',st),('State after',st),('Outlets',outlet)],rows)


STATE_TYPES={
    'track':'Unit','ramp':'Unit','lift':'Unit (logical)','simple-loop':'Marble at return',
    'direct-bit':'Bool','direct-loop':'Bool × Marble at return','direct-counter':'Bool × Bool × Marble at return',
    'direct-inc':'Bool × Bool','direct-dec':'Bool × Bool','merge':'Unit',
    'barrel':'Optional marble','magnetic':'Unit','phase':'Protocol state',
    'direct-shared':'Bool at readiness','relay':'Bool at readiness',
    'direct-decjz':'Bool × Bool at readiness','direct-bidirectional':'Bool × Bool at readiness','direct-fixed-counter':'Bool × Bool at readiness',
}

def emit(b,key):
    r=catalogue()[key]
    b.anchor('component-'+key)
    b.h('Component · '+TITLES[key])
    b.p(r.get('transition') or 'The declared local rule routes a marble through the named ports.')
    b.block(plates(r,key))
    if len(projected(r)['routes'])>10:b.block(graph_plate(r))
    ident='Leaf' if not r['parts'] else 'Composite'
    view=projected(r)
    children=', '.join(display_name(p['id'],r)+' ('+p['kind']+')' for p in view['parts']) or 'None'
    if r.get('display') and any(p['path'] for p in view['routes']):children+='; T paths expand to the original serial parts.'
    inputs=', '.join(r['inputs']) or 'None after loading'
    outputs=', '.join(r['outputs']) or 'None; observe a return'
    b.note('Composition and interface',f'<b>{ident}.</b> {escape(children)}<br/>'
           f'<b>Inlets:</b> {escape(inputs)}. <b>Outlets:</b> {escape(outputs)}.<br/>'
           f'<b>Boundary state type:</b> {escape(STATE_TYPES[key])}. {escape(r.get("state") or "No retained logical state.")}')
    b.h('Transition function')
    b.block(component_table(r,key))
    if r.get('derivation'):
        b.h('Compose the child tables')
        if r['derivationKind']=='macro':
            b.p('This complete request follows the child switch tables in the listed order. The new pose selects the next socket according to the fixed wiring. Transport and helper contacts expand inside the indicated child.')
            columns=['Child and inlet','Before','After','Outlet','Next inlet']
        elif r['derivationKind']=='room':
            b.p('A Blind request: every contact is taken from the executable schedule, until the same helper is home and the Shared Bit is ready.')
            columns=['Component','Marble B at','Marble C at','Data pose','Boundary']
        else:
            b.p('Follow the local leaf transitions in order, carrying each emitted marble to the next inlet.')
            columns=['Leaf and inlet','Before','After','Outlet','Marbles emitted']
        derivation=[[*row[:-1], 'M' if row[-1] in ('B','C') else row[-1]] for row in r['derivation']] if key in POLYMORPHIC and r['derivationKind']=='leaf' else r['derivation']
        b.block(table(columns,derivation,[1.5,1.1,1.1,.85,1.4] if r['derivationKind']=='room' else [1.55,.75,.75,.80,1.4],rh=21,fs=10.1,mono=[1,2]))
    scope=SCOPES.get(key)
    if scope:b.p(scope)
    if key=='phase':
        b.block(table(['Contact','Marble B at','Marble C at','C rocker','H rocker','Data pose'],
                      r['trace'],[1,1.1,1.1,.82,.82,.95],rh=22,fs=10,mono=[3,4,5]))
    # A precise port list is always legible even when a compact diagram has crossings.
    if view['routes']:
        for start in range(0,len(view['routes']),12):
            rows=[[display_name(p['from'],r),SYMBOLS[p['direction']] if p['path'] else '—',display_name(p['to'],r)] for p in view['routes'][start:start+12]]
            b.block(table(['From socket','Path','To socket'],rows,[2.2,.7,2.2],rh=19,fs=10,mono=[0,1,2]))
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
    b.block(transition_grid([('Inlets',[('Entry / rule',[''])]),('State before',[('State',[''])]),
        ('State after',[('State',[''])]),('Outlets',[('Destination',[''])])],
        [[arrival,before,after,out] for before,arrival,after,out in rows],rh=23))
    b.p(scope)


def program_record(b,data):
    # Parse the exact Marbly listing already executed by programs.mjs.
    d=data['bit']; parts=[]; wires=[['program.start','I0.in']]
    for line in d['assembly'].splitlines():
        label,op=line.split(': ',1); ins=op.split()
        parts.append({'id':label,'kind':ins[0],'leaf':False})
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
        rows,'Instruction-level wiring from the actual compiled listing. The table is one complete executed input, not an exhaustive trace of all Shared Bit contacts. The compiler expands each instruction into the UMC network; a connected physical processor is not qualified.')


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


def transport_section(b):
    """A single conceptual rule, with a real source-checked example."""
    b.h('Component · Transport (T)')
    b.p('A track has one inlet, one outlet and no logical memory. It transports the same marble. Chain three tracks and the composite has the same interface and transition, provided each handoff succeeds.')
    def paint(x,y):
        rect(x,y,A,114,sand)
        u=[x+43,x+143,x+250,x+357,x+A-41]
        for v,label in zip(u,['in','T₁','T₂','T₃','out']):text(v,y+25,label,11,'Code',ink,'mid')
        for i in range(4):arrow(u[i]+15,y+21,u[i+1]-15,y+21,[LEVEL,DOWN,UP,LEVEL][i],1.6)
        text(x+A/2,y+48,'T₁ ; T₂ ; T₃ = T',12,'Code',ink,'mid')
        text(u[0],y+78,'in',11,'Code',ink,'mid');text(u[-1],y+78,'out',11,'Code',ink,'mid')
        arrow(u[0]+17,y+74,u[-1]-17,y+74,UP,2.3)
        text(x+A/2,y+67,'T↑',11,'Code',UP,'mid')
        for i,(label,col) in enumerate([('Ascends',UP),('Descends',DOWN),('Level',LEVEL),('Unplaced',OPEN)]):
            q=x+12+i*A/4
            rule(q,y+101,q+21,y+101,col,2)
            text(q+26,y+105,label,10.2,'Bold',ink)
    b.block((114,paint))
    b.p('The colors describe the whole ordered path. Red means at least one ascent (a lift or other energy source is needed), even if a later descent cancels its net height. Green means a descent with no ascent; blue means level throughout. Grey means that the geometry is open. The arrows are a compact projection, not a replacement for the measured route.')
    b.note('Composition of transition tables',
        'If a component has children with state spaces S₁, …, Sₙ, its internal state includes their product and any marbles waiting or in flight. Apply a child table at its inlet; send each emission along its named wire. Repeat until a public exit or the chosen observation boundary. The resulting table is the projection of this wired execution. Feedback and synchronization may require more than one round, or may fail to terminate. The table must not silently assume a favorable arrival schedule. Each inlet gets a column. The single Outlets column lists the actual destination and marble type, such as right: M. A dash means no emission. Multiple emissions list the port and each marble type; repetitions count multiplicity, not distinct identities. The order is unspecified unless the contract specifies it. Marbles of the same type are interchangeable in the logical model. M denotes an arbitrary material-preserving marble; write B or C only where material or the protocol matters. Blank inlet cells mean no arrival at that port. No row is a transition with no arrival.')
    b.note('One transition, two representations',
        'T(s, in, m) = (s, out, m). Its state is empty. The same marble reaches the same next socket. This is an untimed contract for admissible passages, not a claim about elapsed time, momentum, simultaneous arrivals or stock fit. Supports stay in the assembly and 3D model, not the wiring. A green contour is a leaf; a brown contour is a composite. The intermediate track IDs and their ordered elevation profile remain available in the source.')
