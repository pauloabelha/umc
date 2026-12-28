import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';
import {barrel, merge, sort} from './contracts.mjs';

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
export function checkInput(board, material, inlet, waiting) {
  if (!Object.hasOwn(materials,material) || !Object.hasOwn(board.entries,inlet))
    throw Error('Illegal marble or inlet');
  if (waiting === material) throw Error('Expected the other material');
}

export function createSemantics(name, cut = null) {
  const board = assemblies[name];
  const wires = new Map(board.edges.filter(e=>e.from!==cut).map(e=>[e.from,e.to]));
  const kinds = new Map(board.children.map(c=>[c.id,c.kind]));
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
    const [id, input] = port.split('.');
    let out;
    switch (kinds.get(id)) {
      case 'M-03': out=merge(input); break;
      case 'M-18': out=barrel(...balls); break;
      case 'M-56': out=sort(balls[0]); break;
      case 'T-08': case 'T-17': case 'B-01':
        if (input!=='in') throw Error('Unknown track port');
        out='out'; break;
      default: throw Error('Missing leaf '+id);
    }
    const from = out && id+'.'+out;
    const exit = board.exits[from] ?? null;
    const to = wires.get(from) ?? null;
    status = !out ? 'waiting' : exit ? 'pass' : to ? 'running' : 'fail';
    waiting = out ? null : balls[0];
    history.push({tick:++tick, enter:port, balls:[...balls], from, to, exit, status});
    port = to;
    if (exit) balls=[];
  }
  return {drop, step, history, get tick(){return tick}, get status(){return status},
    get waiting(){return waiting}, get active(){return port?.split('.')[0] ?? (waiting ? board.id+'/tray' : null)},
    get balls(){return [...balls]}};
}
