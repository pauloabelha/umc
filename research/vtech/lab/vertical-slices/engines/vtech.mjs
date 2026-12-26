import assert from 'node:assert/strict';
import {OneBarrelNet} from '../../one-barrel-net.mjs';

/** Semantic native VTech backend. Observers never control execution and
 * even the instruction trace length is not supplied to this engine. */
export function runVTech(native,schedule,{limit=10000,observer=null}={}) {
  assert.equal(native.schema,'vtech-net/v1');
  const net=new OneBarrelNet(native.wire,native.initial,native.entry,schedule);
  const events=[],boundaries=[],entries=new Set(native.entries);
  while(net.cursor>=0){
    assert.ok(events.length<limit,'VTech execution budget');
    const actual=net.step(observer?e=>observer.contact(e):undefined);
    events.push(actual);observer?.crossing(actual);
    if(net.cursor===-2||entries.has(net.cursor)){
      boundaries.push({at:events.length,cursor:net.cursor,bits:net.bits.slice(),debt:net.debt});
    }
  }
  assert.equal(net.cursor,-2,'Native fault instead of HALT');net.balance();
  return {events,boundaries,cursor:net.cursor,schedule,contacts:net.contacts,
    debt:net.debt,baseCost:net.baseCost,...(observer?observer.receipt():{})};
}
