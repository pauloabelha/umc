import {locateRouteCell} from '../lattice-layout.js';

// First visit entered strictly after the query (same-time handoffs go to
// the receiver). Used by both point queries and bounded history windows.
function upperBound(visits,time) {
  let low=0,high=visits.length;
  while(low<high) {
    const mid=Math.floor((low+high)/2);
    if(visits[mid].enteredAt<=time) low=mid+1;
    else high=mid;
  }
  return low;
}

// Occupancy is discrete. Live queries use maps; past queries binary-search visits.
export class MarbleTracker {
  #visits = new Map();
  #latest = new Map();
  #occupants = new Map();
  #time = 0;

  advanceTo(time) {
    if (!Number.isFinite(time) || time < this.#time) throw new Error('Tracking time must move forward');
    this.#time = time;
  }

  enter(id, {component, input, output, time, duration, from, to, route = null, wait = 0, entryCell = null}) {
    if (typeof id !== 'string' || !id || typeof component !== 'string' || !component ||
        !Number.isFinite(time) || time < this.#time || !Number.isFinite(duration) || duration < 0 ||
        ![from, to].every(p => Array.isArray(p) && p.length === 3 && p.every(Number.isFinite))) {
      throw new Error('Invalid marble visit');
    }
    const visits = this.#visits.get(id) ?? [];
    const previous = visits.at(-1);
    if (previous && (previous.exitedAt === null || time < previous.exitedAt)) throw new Error('Marble already occupies a component');
    const visit = {component, input, output, enteredAt: time, expectedExitAt: time + duration,
      exitedAt: null, from: [...from], to: [...to], route, wait, entryCell};
    visits.push(visit);
    this.#visits.set(id, visits);
    this.#latest.set(id, visit);
    if (!this.#occupants.has(component)) this.#occupants.set(component, new Set());
    this.#occupants.get(component).add(id);
  }

  exit(id, time) {
    const visit = this.#latest.get(id);
    if (!visit || visit.exitedAt !== null || time !== visit.expectedExitAt) throw new Error('Invalid marble exit');
    visit.exitedAt = time;
    const residents = this.#occupants.get(visit.component);
    residents.delete(id);
    if (!residents.size) this.#occupants.delete(visit.component);
  }

  occupants(component) {return [...(this.#occupants.get(component) ?? [])];}

  locate(id, time = this.#time) {
    if (!Number.isFinite(time) || time < 0 || time > this.#time) throw new Error('Time is outside recorded execution');
    const visits = this.#visits.get(id);
    if (!visits) throw new Error('Unknown marble');
    let visit;
    if (time === this.#time) visit = this.#latest.get(id); // O(1) live lookup
    else visit=visits[upperBound(visits,time)-1];
    if (!visit || visit.enteredAt > time) return {id, time, status: 'not-entered', component: null};
    const exited = visit.exitedAt !== null && time >= visit.exitedAt;
    const startsAt=visit.enteredAt+visit.wait;
    const cell=exited?null:locateRouteCell(visit.route,time,startsAt,visit.expectedExitAt-startsAt) ??
      (time===visit.enteredAt && visit.entryCell ? [...visit.entryCell] : null);
    return {id, time, cell, routeId:visit.route?.id??null, status: exited ? 'exited' : 'inside', component: exited ? null : visit.component,
      lastComponent: visit.component, input: visit.input, output: visit.output,
      enteredAt: visit.enteredAt, expectedExitAt: visit.expectedExitAt,
      elapsed: Math.min(time, visit.expectedExitAt) - visit.enteredAt,
      position: [...(exited ? visit.to : visit.from)]};
  }

  all(time = this.#time) {return [...this.#visits.keys()].map(id => this.locate(id, time));}
  history(id,{time=this.#time,limit=Infinity,components=null}={}) {
    const visits=this.#visits.get(id);
    if (!visits) throw new Error('Unknown marble');
    if(!Number.isFinite(time)||time<0||time>this.#time||
      !(limit===Infinity||Number.isSafeInteger(limit)&&limit>=0)) throw new Error('Invalid history window');
    const end=time===this.#time?visits.length:upperBound(visits,time);
    if(!components) return structuredClone(visits.slice(Math.max(0,end-limit),end));
    const matches=[];
    for(let i=end-1;i>=0&&matches.length<limit;i--) {
      if(components.has(visits[i].component)) matches.push(visits[i]);
    }
    return structuredClone(matches.reverse());
  }
}
