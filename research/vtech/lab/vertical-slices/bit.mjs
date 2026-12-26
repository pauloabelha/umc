// One retained bit, one flip, one explicit termination.
// The unrelated bit exercises the frame condition, not a hidden input.
export const BitFlip = Object.freeze({
  id: 'bit-flip',
  title: 'One retained bit: NOT',
  architecture: Object.freeze({dataBits: 2, slots: 2}),
  cases: Object.freeze([0,1].flatMap(x => [0,1].map(frame => Object.freeze({x,frame})))),
  source({x,frame}) {
    return `bit x = ${x};\nbit frame = ${frame};\nflip(x);\nhalt();`;
  },
  expected({x,frame}) {
    return {initialData:x + 2*frame, finalData:1-x+2*frame,
      checkpoints:[{pc:1,halt:false,data:1-x+2*frame},
        {pc:null,halt:true,data:1-x+2*frame}]};
  }
});
