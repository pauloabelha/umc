import sys
from pathlib import Path
base,root=map(Path,sys.argv[1:])
p=root/'research/shared-toggle/blind-collector-next/probe.mjs'
src=p.read_text()
head=src[:src.index('const rows=[]')]
(base/'run.mjs').write_text(head+'''
export {wrap};
''')
