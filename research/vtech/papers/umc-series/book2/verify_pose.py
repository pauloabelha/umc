"""Independent checks of the book's printed ideal pose convention and repair path."""
import ast,re
from pathlib import Path
s=Path(__file__).with_name('build.py').read_text()
matched=re.search(r"table\(\['site','outlet 0','outlet 1','outlet 2'\],(\[\[.*?\]\]),\[CW/4\]",s)
assert matched
wires=ast.literal_eval(matched.group(1))
def run(start,poses):
 b=poses[:]
 visits=0
 while isinstance(start,int):
  i,port=divmod(start,2)
  b[i]=1-b[i]
  start=wires[i][1+(2 if port else b[i])]
  visits+=1
  assert visits<=18
 return start,b,visits
clear=[1,1]+[0]*8;set_=[0]*10
assert run(1,clear)==('E',set_,18)
for lane in range(2):
 assert run(2*lane,clear)==('M'+str(lane),clear,10)
 assert run(2*lane,set_)==('H'+str(lane),clear,6)
assert "['repair R0','001','6'],['repair R1','011','4'],['repair R2','111','0 (Zero)']" in s
count=0
for width in range(1,11):
 for value in range(1<<width):
  pose=[1-((value>>i)&1) for i in range(width)]
  bits=pose[:]
  for i in range(width):
   bits[i]=1-bits[i]
   if bits[i]==1:
    end='Nonzero';break
  else:
   for i in range(width):bits[i]=1-bits[i]
   end='Zero'
  read=sum((1-b)*(1<<i) for i,b in enumerate(bits))
  assert (end,read)==(('Nonzero',value-1) if value else ('Zero',0))
  count+=1
print('Marker: all 5 cases; DECJZ: all',count,'values at widths 1..10; correct low-first repair.')
