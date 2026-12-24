#!/usr/bin/env python3
"""Render every page (including vector drawings) and extract every displayed raster.
Images stay in the local derived atlas; original documents remain the authority.
"""
import argparse, hashlib, json
from pathlib import Path
import fitz

def digest(b): return hashlib.sha256(b).hexdigest()
def run(source, dest):
    dest.mkdir(parents=True, exist_ok=True)
    docs=[]
    for file in sorted(source.glob('*.pdf')):
        doc=fitz.open(file); pages=[]; folder=dest/file.stem; folder.mkdir(exist_ok=True)
        for i,page in enumerate(doc,1):
            png=page.get_pixmap(matrix=fitz.Matrix(1.5,1.5), alpha=False).tobytes('png')
            name=f'page-{i:03}.png'; (folder/name).write_bytes(png)
            rasters=[]
            for image in page.get_image_info(xrefs=True):
                xref=image['xref']; entry={'bbox_pt':list(image['bbox']),'xref':xref,'width_px':image['width'],'height_px':image['height']}
                if xref:
                    raw=doc.extract_image(xref); data=raw['image']; name=f'img-{xref}.{raw["ext"]}'; (folder/name).write_bytes(data); entry.update(file=name,sha256=digest(data))
                else: entry['note']='Inline image preserved in complete page rendering.'
                rasters.append(entry)
            pages.append({'page':i,'render':f'page-{i:03}.png','sha256':digest(png),'raster_occurrences':rasters})
        docs.append({'file':file.name,'sha256':digest(file.read_bytes()),'pages':pages})
    report={'documents':docs,'counts':{'pdfs':len(docs),'pages':sum(len(d['pages']) for d in docs),'raster_occurrences':sum(len(p['raster_occurrences']) for d in docs for p in d['pages'])}}
    (dest/'index.json').write_text(json.dumps(report,indent=2)+'\n'); print(report['counts'])
if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('source',type=Path); p.add_argument('destination',type=Path); a=p.parse_args(); run(a.source,a.destination)
