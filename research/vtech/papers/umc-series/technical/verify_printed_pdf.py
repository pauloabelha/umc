from pathlib import Path
import subprocess,re
P=Path(__file__).parent
t=subprocess.check_output(['pdftotext','-layout',str(P/'UMC-Technical-Report-The-Verified-Stack.pdf'),'-']).decode()
pages=t.split('\f')
events=[];w={};initial={}
for page in pages:
 if 'Every crossing:' in page:
  for line in page.splitlines():
   p=line.split()
   if len(p)==8 and p[3] in ('Br','Bld') and p[0].isdigit():
    n,c,j,port,old,out,new,nxt=p;events.append((int(n),int(c),int(j),port,int(old),int(out),int(new),int(nxt)))
 elif 'Every wire:' in page:
  for line in page.splitlines():
   p=line.split()
   if len(p)==5 and all(re.fullmatch(r'-?\d+',x) for x in p):
    j,b,x,y,z=map(int,p);assert j not in w;w[j]=[x,y,z];initial[j]=b
assert len(w)==136 and len(events)==110
b=[initial[i] for i in range(136)];cursor=51;cost=0
for k,c,j,port,old,out,new,nxt in events:
 assert (c,j,old,new)==(cursor,cursor//2,b[j],1-b[j])
 assert (port=='Bld')==(cursor%2==1)
 assert out==(2 if port=='Bld' else new)
 b[j]=new;cursor=w[j][out];assert cursor==nxt
 cost+=12 if port=='Bld' else 2
 if k==94:assert cursor==107
assert cursor==-2 and cost==770
print('Independently read PDF only: 136 wire rows, 408 destinations, 110 crossings; I1 at 94, HALT at 110, contact budget 770.')
