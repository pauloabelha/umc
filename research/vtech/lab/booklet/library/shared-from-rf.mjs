// Adapted to the three-port convention of the UMC Shared Bit from Ani,
// Demaine, Hendrickson and Lynch, WALCOM 2022, section 2.2 and figure 7.
// https://erikdemaine.org/papers/GadgetsIO_WALCOM2022/paper.pdf#page=10
import {Component} from '../../../../../src/component.js';
import {device} from './device.mjs';
import {rfBit} from './rf-bit.mjs';
import {requestProtocol} from './room.mjs';

// The READ at T reports the *new* data digit. Each trailing flag begins
// at logical zero. Its two allowed physical representations are 00 and 11.
export function sharedFromRF(t = '00', p = '00', q = '00') {
  if (!/^[01]{2}$/.test(t) || ![p,q].every(x => ['00','11'].includes(x))) {
    throw Error('Invalid data or uncleared route flags');
  }
  const bit = (name,xy) => rfBit(+xy[0],+xy[1],name);
  const ids=[['Q/Y/D','Q/X/D'],['P/Y/D','P/X/D'],['T/Y/D'],['T/X/D']];
  return Component.compose({
    id:'Shared',kind:'Shared Bit from RF-bits',lessonId:'shared-from-rf',inputs:['S','L'],outputs:['0','1','Lexit'],
    state:'T stores the data pose. P and Q are clear between operations.',
    transition:'Both inlets flip T. S reports the new pose. L takes Lexit.',
    source:'research/vtech/lab/booklet/library/shared-from-rf.mjs',
    limits:'Ideal fixed connections. Allow one C at a time at a ready boundary.',
    probe: {...requestProtocol, digits: ids, readout: {parts: ['T', 'P', 'Q']}},
    presentation: {valueLabel: 'TPQ', poseLabel: 'Initial T P Q pose pairs'},
    children:[bit('T',t),bit('P',p),bit('Q',q),device('merge','J'),device('merge','K')],
    wires:[
      ['Shared.L','J.left'], ['Q.R1','J.right'], ['J.out','T.FLIP'],
      ['T.Done','P.READ'], ['P.R0','Shared.Lexit'], ['P.R1','K.right'],
      ['Shared.S','K.left'], ['K.out','P.FLIP'], ['P.Done','Q.FLIP'],
      ['Q.Done','Q.READ'], ['Q.R0','T.READ'], ['T.R0','Shared.0'], ['T.R1','Shared.1'],
    ].map(([from,to])=>({from,to})),
  });
}
