"""Create a linked edition of the original 51-page booklet without rewriting it."""
import hashlib,json
from pathlib import Path
import fitz
D=Path(__file__).resolve().parent
src=D/'Universal-Marble-Computer.pdf'
assert hashlib.sha256(src.read_bytes()).hexdigest()=='fbddb3d7ae3601311b4cd3ccf037bdd6cd51ac8ee8d1e519a189eeb56fcbeb17'
chapters=json.loads((D/'../../lab/booklet/chapters.json').read_text())
base='https://umc-rust.vercel.app/research/vtech/lab/booklet/index.html'
pages={}
for lesson,items in chapters.items():
    for n in items:
        assert n not in pages
        pages[n]=lesson
with fitz.open(src) as doc:
    assert len(doc)==51
    for n,lesson in pages.items():
        page=doc[n-1]
        label='Open the executable companion: '+lesson.replace('direct-','direct ')
        rect=fitz.Rect(49,page.rect.height-24,400,page.rect.height-5)
        # Only a new margin annotation; original prose and figures untouched.
        page.insert_text((49,page.rect.height-10),label,fontsize=8,color=(.15,.38,.32))
        page.insert_link({'kind':fitz.LINK_URI,'from':rect,'uri':base+'?lesson='+lesson})
    doc.save(D/'Universal-Marble-Computer-Interactive.pdf',garbage=4,deflate=True)
with fitz.open(src) as a,fitz.open(D/'Universal-Marble-Computer-Interactive.pdf') as b:
    assert len(a)==len(b)==51
    for n in range(1,52):
        orig=a[n-1].get_text().strip();new=b[n-1].get_text().strip()
        if n in pages:
            lesson=pages[n];label='Open the executable companion: '+lesson.replace('direct-','direct ')
            assert new==orig+'\n'+label,(n,new[-150:])
            assert any(x.get('uri')==base+'?lesson='+lesson for x in b[n-1].get_links())
        else:assert new==orig,n
print(f'{len(pages)} linked pages; all original extracted text preserved.')
