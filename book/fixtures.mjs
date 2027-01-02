// Editorial addresses only. Definitions, placement and execution are supplied
// by the existing Component and Circuit contracts.
export const fixtureWindows=Object.freeze({
  'component-track':{id:'top-track',title:'Track',evidence:'8/8 consecutive nominal drops in the tested model.'},
  'component-ramp':{id:'ramp',title:'Ramp',evidence:'8/8 consecutive nominal drops in the tested model.'},
  'component-lift':{id:'elevator',title:'Elevator',evidence:'The candidate can fail: five consecutive releases passed, then one escaped. The fresh 0.5 s phase grid passed 15/16 per nominal label.'},
  'component-merge-bit':{id:'merge-toggle',title:'Merge followed by a Bit',heading:'Component · Merge followed by a Bit',projection:'merge-bit',profileLabel:'Initial bit',profiles:[
    {id:'0',label:'0',evidence:'Both inlets and both marble types checked; no connected physical placement.'},
    {id:'1',label:'1',evidence:'Both inlets and both marble types checked; no connected physical placement.'},
  ]},
  'component-transport':{id:'transport',title:'Transport',heading:'Component · Transport (T)',profiles:[
    {id:'level',label:'Level · T',path:['back-track','bend-3','return-track'],evidence:'8/8 nominal repeated drops.'},
    {id:'descending',label:'Descending · T↓',path:['ramp','bend-2','back-track'],evidence:'The first nominal drop escaped. The individual ramp passing does not prove its handoff.'},
    {id:'ascending',label:'Ascending · T↑',path:['elevator','top-track','bend-1'],evidence:'8/8 nominal repeated drops in one continuous world.'},
  ]},
});
export function fixtureKeys(block){
  return Object.entries(fixtureWindows).filter(([key,fixture])=>
    block.anchors?.includes(key)||(fixture.heading&&block.type==='heading'&&block.title===fixture.heading)).map(([key])=>key);
}
