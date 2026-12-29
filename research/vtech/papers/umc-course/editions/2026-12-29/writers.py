"""The binary source tapes and the common four-symbol interpreter input."""
from layout import A, arrow, gray, ink, peach, pine, rect, rule, rust, sand, text, white


def writer_tapes():
    """Trace Cocke.Examples.writer from the blank tape, showing squares −1 to 1."""
    def paint(x, y):
        rect(x, y, A, 149, sand)
        centers = [x + 135, x + 286, x + 437]
        for u, title in zip(centers, ['Start', 'After moving right', 'Back at the origin']):
            text(u, y+18, title, 10.8, 'Bold', pine, 'mid')
            for i in (-1, 0, 1):
                text(u+31*i, y+36, '−1' if i == -1 else i, 10, 'Code', gray, 'mid')
        for bit in (0, 1):
            v = y+57+39*bit
            text(x+11, v+4, f'Writer {bit}', 11, 'Bold', ink)
            tape = [0, 0, 0]
            head = 0
            for step, u in enumerate(centers):
                for i in (-1, 0, 1):
                    changed = step == 2 and i == 1
                    rect(u+31*i-14.5, v-14, 29, 28,
                         pine if i == head else peach if changed else white, 2)
                    text(u+31*i, v+5, tape[i+1], 14, 'Code',
                         white if i == head else rust if changed else ink, 'mid')
                if step < 2:
                    arrow(u+53, v, u+97, v, gray, 1.2)
                    tape[head+1] = 1 if step == 0 else bit
                    head += 1 if step == 0 else -1
            assert head == 0 and tape == [0, 1, bit]
        for u, colour, label in [(x+88, pine, 'Square under the head'), (x+286, peach, 'Square to compare')]:
            rect(u, y+125, 12, 12, colour, 1)
            text(u+19, y+135, label, 10.4, 'Text', ink)
    return 149, paint


def writer_inputs():
    """One drawn cell per symbol of the common input in Seven.Examples.same_input."""
    lengths = (20, 4, 28, 4)
    cells = sum(lengths) + len(lengths)
    assert cells == 60

    def paint(x, y):
        rect(x, y, A, 105, sand)
        start, finish = x+97, x+A-15
        pitch = (finish-start)/cells
        text(x+10, y+18, 'Program', 10.5, 'Bold', pine)
        text(start, y+18, 'The same 60 cells of data for both writers', 10.5, 'Bold', pine)
        rect(x+10, y+31, 76, 20, ink, 2)
        text(x+48, y+45, 'Covered', 10.2, 'Bold', white, 'mid')
        pos = 0
        for count in lengths:
            u = start + pitch*pos
            rect(u, y+31, pitch-1, 20, rust)
            for k in range(1, count+1):
                rect(u+pitch*k, y+31, pitch-1, 20, pine)
            pos += count+1
            end = start + pitch*pos - 1
            rule(u+pitch, y+56, end, y+56, gray, .8)
            text((u+pitch+end)/2, y+70, count, 11, 'Code', ink, 'mid')
        arrow(start+pitch/2, y+81, start+pitch/2, y+54, rust, 1.2)
        text(start+pitch/2, y+95, 'Cell 0', 10.1, 'Bold', rust, 'mid')
        for u, colour, label in [(x+236, rust, 'Delimiter'), (x+346, pine, 'One mark')]:
            rect(u, y+83, pitch-1, 12, colour)
            text(u+12, y+94, label, 10.4, 'Text', ink)
    return 105, paint
