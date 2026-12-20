// Custom fixed plastic, dimensions in metres. The rocker is untouched.
const center = .09;
const pitch = .125;
const top = z => -.07 + pitch * (z - .13);
const rotation = (i, angle) => {
  const q = [0,0,0,Math.cos(angle/2)];
  q[i] = Math.sin(angle/2);
  return q;
};
export const shelfPlane = .21;
export const trayPlane = -.47;
export const trayHeight = top(trayPlane);

export function receiver(control = 'intact', innerLips = true) {
  const bodies = [];
  function box(id, position, size, rot = [0,0,0,1]) {
    bodies.push({id:'receiver/'+id, position, shape:{kind:'box',size}, rotation:rot,
      motion:'fixed', friction:.2, restitution:0, color:'#007773'});
  }

  // The two shelves sit just below the far halves of the original mouths.
  if (control !== 'no-shelves') for (const sign of [-1,1]) {
    const tilt = -sign*Math.atan2(.012,.16);
    const x = center + sign*.17;
    const length = Math.hypot(.16,.012);
    box('shelf'+sign, [x+.002*Math.sin(tilt),-.011-.002*Math.cos(tilt),.105],
      [length,.004,.030],rotation(2,tilt));
    for (const z of innerLips ? [.089,.121] : [.121]) {
      box('lip'+sign+'-'+z,[x-.012*Math.sin(tilt),-.011+.012*Math.cos(tilt),z],
        [length,.024,.002],rotation(2,tilt));
    }
  }

  const tilt = -Math.atan(pitch);
  if (control !== 'no-floor') {
    const mid = (.13-.52)/2;
    box('floor',[center,top(mid)-.002*Math.cos(tilt),mid-.002*Math.sin(tilt)],
      [.424,.004,Math.hypot(.65,.65*pitch)],rotation(0,tilt));
  }
  box('back',[center,-.065,.128],[.416,.08,.004]);
  for (const sign of [-1,1]) {
    const points = [[.201,.13],[.201,.01],[.026,-.38],[.026,-.52]];
    for (let i=1; i<points.length; ++i) {
      const [a,z] = points[i-1], [b,w] = points[i];
      const angle = Math.atan2(z-w,sign*(b-a));
      const bottom = top(w)-.01;
      box('guide'+sign+'-'+i,[center+sign*(a+b)/2,(bottom-.029)/2,(z+w)/2],
        [Math.hypot(b-a,z-w)+.001,-.029-bottom,.004],rotation(1,angle));
    }
  }
  return bodies;
}

export const openShelf = control => receiver(control, false);
