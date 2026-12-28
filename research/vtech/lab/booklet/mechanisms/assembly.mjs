import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';
import {deviceOutlet} from './contracts.mjs';

// Each refinement exposes exactly the ports of the original room device.
// "from" and "to" are stable sockets. A link here is a *testable handoff*,
// not a promise of snap fit. All handoffs are unpowered in these fixtures.
const room = elaborateRoom();
function define(id, leaves, entries, edges, exits) {
  const device = room.pieces.find(p => p.id === id);
  const same = (ports, labels) => ports.length === labels.length && ports.every(p => labels.includes(p));
  if (!same(device.inputs, Object.keys(entries)) || !same(device.outputs, Object.values(exits)))
    throw Error('Room interface mismatch at ' + id);
  const children = Object.entries(leaves).map(([name, kind]) => ({id:id+'/'+name, kind}));
  const sockets = pairs => Object.fromEntries(Object.entries(pairs).map(([key,value])=>[id+'/'+key,value]));
  return {
    id, children,
    entries:Object.fromEntries(Object.entries(entries).map(([key,value])=>[key,id+'/'+value])),
    edges:Object.entries(edges).map(([from,to])=>({from:id+'/'+from,to:id+'/'+to})),
    exits:sockets(exits)
  };
}

export const assemblies = {
  merge:define('merge0', {left:'T-08', right:'T-08', bowl:'M-03'},
    {left:'left.in',right:'right.in'}, {'left.out':'bowl.left','right.out':'bowl.right'}, {'bowl.out':'out'}),
  barrel:define('B', {tray:'M-18', receiver:'T-08'},
    {in:'tray.in'}, {'tray.out':'receiver.in'}, {'receiver.out':'out'}),
  magnetic:define('X', {strip:'M-56', near:'T-17', far:'B-01'},
    {in:'strip.in'}, {'strip.helper':'near.in','strip.control':'far.in'},
    {'near.out':'helper','far.out':'control'})
};

export const materials = {B:'ordinary',C:'metal'};
// Expose the same admission rule to callers before they submit a request.
export function admittedTypes(waiting) {
  return Object.keys(materials).filter(type => type !== waiting);
}
export function checkInput(board, material, inlet, waiting) {
  if (!Object.hasOwn(materials,material) || !Object.hasOwn(board.entries,inlet))
    throw Error('Illegal marble or inlet');
  if (!admittedTypes(waiting).includes(material)) throw Error('Expected the other material');
}

// Instantiate a fixture at a room site by renaming its sockets. The leaves
// and links are always those of the fixture inspected in isolation.
export function instance(name,id=assemblies[name].id) {
  const board=assemblies[name];
  if(id===board.id)return board;
  const rename=s=>id+s.slice(board.id.length);
  return {
    id,
    children:board.children.map(child=>({...child,id:rename(child.id)})),
    entries:Object.fromEntries(Object.entries(board.entries).map(([k,v])=>[k,rename(v)])),
    edges:board.edges.map(({from,to})=>({from:rename(from),to:rename(to)})),
    exits:Object.fromEntries(Object.entries(board.exits).map(([k,v])=>[rename(k),v])),
  };
}

// Resolve one device through its actual children. The first-exit ledger
// contracts these internal passes into a single active room contact.
export function devicePaths(board, cut = null) {
  const wires = new Map(board.edges.filter(e=>e.from!==cut).map(e=>[e.from,e.to]));
  const kinds = new Map(board.children.map(c=>[c.id,c.kind]));
  const mouths = new Map([...Object.values(board.entries), ...wires.values()].map(s=>{
    const [id,input]=s.split('.');
    return [s,{id,input,kind:kinds.get(id)}];
  }));
  function visit(port, first, second, site, observe) {
    const {kind,input,id}=mouths.get(port);
    const out=deviceOutlet(kind,input,first,second);
    const from=out && id+'.'+out;
    const to=wires.get(from)??null,exit=board.exits[from]??null;
    if(observe)observe({site,id,kind,enter:port,from,to,exit,balls:second?[first,second]:[first]});
    return out ? to??exit??false : null;
  }
  function pass(inlet,first,second,site,observe) {
    let at=board.entries[inlet];
    for(let i=0;i<board.children.length;i++) {
      const next=visit(at,first,second,site,observe);
      if(next===false)throw Error('Disconnected device after '+at);
      if(next===null || !mouths.has(next))return next;
      at=next;
    }
    throw Error('Device cycle '+board.id);
  }
  return {visit,pass};
}

export function createSemantics(name, cut = null) {
  const board = assemblies[name], {visit}=devicePaths(board,cut);
  const history = [];
  let port = null, waiting = null, balls = [], status = 'ready', tick = 0;
  function drop(material, inlet='in') {
    if (port || status==='fail') throw Error('Not ready');
    checkInput(board,material,inlet,waiting);
    port = board.entries[inlet];
    balls.push(material);
    status = 'running';
  }
  function step() {
    if (!port) return;
    visit(port,balls[0],balls[1],null,({from,to,exit})=>{
      status = !from ? 'waiting' : exit ? 'pass' : to ? 'running' : 'fail';
      waiting = from ? null : balls[0];
      history.push({tick:++tick, enter:port, balls:[...balls], from, to, exit, status});
      port = to;
      if (exit) balls=[];
    });
  }
  return {drop, step, history, get tick(){return tick}, get status(){return status},
    get waiting(){return waiting}, get active(){return port?.split('.')[0] ?? (waiting ? board.id+'/tray' : null)},
    get balls(){return [...balls]}};
}
