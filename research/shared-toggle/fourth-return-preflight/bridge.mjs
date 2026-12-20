const L=.66005,R=.68095, yL=-.05726332096338273,yR=-.05764285488009453;
const slope=(yR-yL)/.021,Y=z=>yL+slope*(z-.660),t=.002,dz=-Math.tan(.18)*t;
export const vertices=[-.274,-.226].flatMap(x=>[[x,Y(L),L],[x,Y(R),R],[x,Y(R)-t,R+dz],[x,Y(L)-t,L+dz]]);
export const faces=[[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]];
export const connector={id:'bridge/plate',position:[0,0,0],rotation:[0,0,0,1],motion:'fixed',friction:.08,restitution:0,
 shape:{kind:'trimesh',vertices:vertices.flat(),indices:faces.flatMap(([a,b,c,d])=>[a,b,c,a,c,d])}};
