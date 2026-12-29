"""Build the Fixed Wiring edition from the live course and recorded experiments."""
import json
import subprocess
from io import BytesIO

from circuits import first, repair, evidence
from layout import HERE, PDF, start
from programs import programs, decrement
from reference import reference
from relay import relay


def build():
    data = json.loads(subprocess.check_output(['node', 'programs.mjs'], cwd=HERE))
    buffer = BytesIO()
    book = start(buffer)
    first(book)
    repair()
    programs(data)
    reference(data)
    decrement(data)
    evidence()
    relay()
    book.save()
    PDF.write_bytes(buffer.getvalue())
    print(f'Built {PDF.name} ({PDF.stat().st_size:,} bytes)')


if __name__ == '__main__':
    build()
