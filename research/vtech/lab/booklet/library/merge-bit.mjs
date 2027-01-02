// The exact Merge→Bit used by the serialized/overlapping arrival audit.
import {Component} from '../../../../../src/component.js';
import {device} from './device.mjs';
import {lever} from './room.mjs';

export function mergeBit(pose = 0) {
  if (![0, 1].includes(pose)) throw Error('Expected a binary pose');
  return Component.compose({
    id:'merge-toggle', kind:'Merge followed by a Bit', lessonId:'merge-bit',
    inputs:['left-in','right-in'], outputs:['left','right'],
    state:'The pose of A; J retains nothing.',
    transition:'Either inlet sends the same marble through J into A. A flips and selects its outlet.',
    limits:'Serialized arrivals only. Overlapping arrivals require an explicit order. No connected physical placement has been qualified.',
    source:'research/vtech/lab/booklet/library/merge-bit.mjs',
    physicalSupported:false,
    probe:{digits:[['A']],materialIndependent:true},
    presentation:{valueLabel:'Bit',poseLabel:'Initial bit',showPoses:false,
      wiring:{
        height:148,boxes:{J:[112,37,91,80],A:[288,37,92,80]},
        pins:{'merge-toggle.left-in':[53,66],'merge-toggle.right-in':[53,101],
          'J.left':[112,66],'J.right':[112,101],'J.out':[203,83],
          'A.in':[288,83],'A.left':[380,66],'A.right':[380,101],
          'merge-toggle.left':[453,66],'merge-toggle.right':[453,101]},
        via:{},
      }},
    children:[device('merge','J'),lever({role:'data lever',inputs:['in'],outputs:['left','right']},'A',pose)],
    wires:[{from:'merge-toggle.left-in',to:'J.left'},{from:'merge-toggle.right-in',to:'J.right'},
      {from:'J.out',to:'A.in'},{from:'A.left',to:'merge-toggle.left'},{from:'A.right',to:'merge-toggle.right'}],
  });
}

export const mergeBitLesson=Object.freeze({
  id:'merge-bit',name:'Merge followed by a Bit',poses:['0','1'],poseLabel:'Initial bit',
  make:s=>mergeBit(Number(s)),
  overlap:[['left-in','B'],['right-in','C']],
  copy:[
    '02 · Components', 'Merge followed by a Bit',
    'The Merge accepts either inlet and sends the marble to the same Bit. The Bit toggles. One marble is admitted at a time.',
    'Change the inlet or marble type. Which outlet does the next marble take?',
    'If two arrivals overlap, their ordering is not specified. They can leave by different outlets under different schedules.',
  ],
});
