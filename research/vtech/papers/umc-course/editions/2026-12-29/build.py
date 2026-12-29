"""Generate the continuous edition and companion destinations from original sources."""
import json
import subprocess

import chapters
from flow import Book, HERE
from programs import programs
from foundations import universal, checks
from backmatter import parts, sources
from records import wires
from traces import traces


def build():
    def results(name):
        return json.loads(subprocess.check_output(['node',name+'.mjs'],cwd=HERE))
    data=results('programs')
    opening=results('opening')
    b=Book()
    chapters.first(b,opening)
    chapters.two(b,opening)
    chapters.arithmetic(b,opening)
    chapters.empty(b)
    chapters.waiting(b)
    chapters.shared(b)
    chapters.guard(b)
    chapters.register(b)
    programs(b,data)
    universal(b)
    checks(b,data)
    parts(b)
    traces(b,data)
    wires(b)
    b.answers()
    sources(b)
    b.render()


if __name__ == '__main__':
    build()
