// One semantic step traverses one room, stopping at the first control exit.
// Inherit only validation, scheduling and the boundary ledger. Neither the
// ideal switch transition nor the pinned room transition chooses a destination.
import {OneBarrelNet} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';

import {flipPose} from '../rocker-net.mjs';
import {sort,merge,barrel} from '../mechanisms/contracts.mjs';

const names = {
  B:'B · tipping barrel', X:'X · material sorter', C:'C · control phase lever',
  H:'H · helper phase lever', D:'D · data lever',
  S0:'S₀ · left arm sorter', S1:'S₁ · right arm sorter'
};
const positions = {
  B:'barrel', X:'sorter', C:'phase', H:'phase', D:'mouth',
  S0:'arm0', S1:'arm1', 0:'out0', 1:'out1', Lexit:'out2'
};
const exits = ['0','1','Lexit'];
// Inactive B (normal marble) can owe zero, one or two more contacts.
const held = ['B','H','X'];
const view = s => ({...s, control:positions[s.control], helper:positions[s.helper]});

function network(template) {
  const edges = new Map(), parts = new Map(template.pieces.map(p => [p.id,p]));
  const inputs = new Set();
  for (const {from,to,id} of template.routes) {
    const [src,out] = from.split('.'), [dst,pin] = to.split('.');
    if (!parts.get(src)?.outputs.includes(out) || !parts.get(dst)?.inputs.includes(pin))
      throw Error('Invalid room socket ' + from + ' → ' + to);
    if (edges.has(from) || inputs.has(to)) throw Error('Shared socket without merge');
    edges.set(from,{id,dst,pin});
    inputs.add(to);
  }
  // A merge carries one arrival along its only outlet. It adds no active
  // contact to the Lean cost, but every traversed socket is indispensable.
  return function follow(port, ids) {
    for (let i=0; i<parts.size; ++i) {
      const edge = edges.get(port);
      if (!edge) throw Error('Disconnected room output ' + port);
      ids.push(edge.id);
      if (parts.get(edge.dst).role !== 'merge') return edge.dst;
      port = edge.dst + '.' + merge(edge.pin);
    }
    throw Error('Merge cycle');
  };
}

// At a boundary q is the complement of the physical pose. The same
// transition as the ordinary Bit drives the data and both phase levers.
function rocker(s, key, left, right) {
  const pose = flipPose(1-s[key]);
  s[key] = 1-pose;
  return pose ? right : left;
}

// Return an outlet of this device, never the next device. At X and the arm
// sorters it is the material of the marble that preserves the distinction
// after fan-in. The B barrel releases both arrivals in a single contact.
function outlet(s, device, who) {
  switch (device) {
    case 'B': return barrel('B','C');
    case 'X': case 'S0': case 'S1': return sort(who === 'helper' ? 'B' : 'C');
    case 'D': return rocker(s,'bit','left','right');
    case 'C': return rocker(s,'cPhase','return','exit');
    case 'H': return rocker(s,'hPhase','data','return');
    default: throw Error('Missing active device ' + device);
  }
}

function ready(s) {
  const stage = held.indexOf(s.helper);
  if (stage < 0 || s.cPhase || s.hPhase !== Number(stage !== 0))
    throw Error('Unready room at control exit');
  return stage;
}

export class LeafNet extends OneBarrelNet {
  constructor(wire, initial, cursor, options = {}) {
    super(wire, initial, cursor, options);
    this.follow = network(options.roomTemplate ?? elaborateRoom());
  }

  static restore(wire, snapshot, options = {}) {
    const checked = OneBarrelNet.restore(wire,snapshot,options);
    return Object.assign(new LeafNet(wire,checked.bits,0,options),checked);
  }

  // Material labels C and B correspond to control and normal respectively.
  contact(s, site, who, record, idle, ingressIds) {
    const device = s[who === 'both' ? 'control' : who];
    const before = record && view(s), routeIds = [];
    const next = this.follow(device + '.' + outlet(s,device,who), routeIds);
    if (who === 'both') s.control = s.helper = next;
    else s[who] = next;
    record?.({site, who, idle, part:names[device], device, before, room:view(s),
      routeIds, ingressIds, marble:who === 'both' ? 'BC' : who === 'helper' ? 'B' : 'C'});
  }

  idleOne(site, record) {
    const r = this.stages[site];
    if (!r) throw Error('Helper already waiting');
    const s = {control:'Lexit', helper:held[r], bit:this.bits[site], cPhase:0, hPhase:1};
    this.contact(s,site,'helper',record,true,[]);
    const stage = ready(s);
    if (stage !== r-1 || s.bit !== this.bits[site]) throw Error('Bad idle return');
    this.setStage(site,stage);
    this.contacts++;
    this.idleContacts++;
  }

  step(record) {
    if (this.cursor < 0) return null;
    this.idleReturns(record);
    const site = this.cursor >> 1, line = this.cursor & 1, entrance = line ? 'L' : 'S';
    const old = this.bits[site], r = this.stages[site], ingress = [];
    const s = {control:this.follow(entrance + '.out',ingress), helper:held[r],
      bit:old, cPhase:0, hPhase:Number(r !== 0)};
    let n = 0;
    while (!exits.includes(s.control)) {
      if (n >= 14) throw Error('No first exit in 14 contacts');
      const helperFirst = this.priority === 'helper' ||
        (this.priority === 'random' && this.random() < .5);
      const who = s.control === 'B' ? (s.helper === 'B' ? 'both' : 'helper')
        : s.helper !== 'B' && helperFirst ? 'helper' : 'control';
      this.contact(s,site,who,record,false,n === 0 ? ingress : []);
      n++;
    }
    const out = exits.indexOf(s.control), next = this.wire[3*site+out], stage = ready(s);
    if (!Number.isInteger(next) || next === -1 ||
        next < -1-this.terminalCount || next >= 2*this.bits.length)
      throw Error('Disconnected room exit ' + site + '.' + out);
    this.bits[site] = s.bit;
    this.setStage(site,stage);
    this.cursor = next;
    this.contacts += n;
    this.activeContacts += n;
    this.baseCost += line ? 12 : 2;
    this.calls++;
    this.balance();
    return {site, entrance, old, out, next, bit:s.bit};
  }
}
