from pathlib import Path
p=Path('src/backends/physical.js')
s=p.read_text()
a="const p=body.translation(),q=body.rotation();return {id,position:[p.x*scale,p.y*scale,p.z*scale],rotation:[q.x,q.y,q.z,q.w]}"
b="const p=body.translation(),q=body.rotation(),w=body.angvel();return {id,position:[p.x*scale,p.y*scale,p.z*scale],rotation:[q.x,q.y,q.z,q.w],angularVelocity:[w.x/timeScale,w.y/timeScale,w.z/timeScale]}"
c="const p = body.translation(), v = body.linvel();"
d="const p = body.translation(), v = body.linvel(), w = body.angvel();"
e="velocity: [v.x*timeScale, v.y*timeScale, v.z*timeScale],mechanisms:"
f="velocity: [v.x*timeScale, v.y*timeScale, v.z*timeScale],angularVelocity:[w.x/timeScale,w.y/timeScale,w.z/timeScale],mechanisms:"
for old,new in [(a,b),(c,d),(e,f)]:
 assert s.count(old)==1,old
 s=s.replace(old,new)
p.write_text(s)
