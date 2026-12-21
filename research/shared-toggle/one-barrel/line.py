"""Run finite inscriptions with one physical-phase record per room.

The room transition table is generated from trajectories of the three
levers, three sorters and one barrel. It has no entry for an ideal flip.
Each cell uses the same serialized Minsky wires as the existing examples.
The reference board runs separately, after each relay run, for comparison.
"""
from pathlib import Path
import sys

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import replay
sys.path.insert(0, str(HERE.parent / 'universality'))
import examples
from audit import BOUNDARY, LIMIT, check, locate, parse


def compile_rooms(states):
    """Keep every complete history. The event order varies across visits."""
    def outcomes(inlet, state):
        paths = []
        for path in replay.histories([inlet + state]):
            end = path[-1]
            tips = sum(a[:2] == "BB" and b[:2] == "XX" for a, b in zip(path, path[1:]))
            paths.append((states.index(end[1:]), int(end[0]), len(path)-1, tips))
        return tuple(paths)

    return tuple(tuple(outcomes(inlet, state) for state in states)
                 for inlet in (replay.ENTRIES["S"], replay.ENTRIES["T"]))


class Line:
    def __init__(self, board):
        self.board = board
        # Indices zero and one are the two fully parked initial rooms.
        self.states = sorted(replay.CHECKPOINTS)
        check(self.states[:2] == ["B000", "B100"], "initial tilts")
        self.paths = compile_rooms(self.states)

    def execute(self, program, data):
        board = self.board
        image = program + data
        check(board.lo <= 0 and len(image) <= board.hi + 1, "insufficient space")
        banks = {x: bytearray(board.ready[image[x] if 0 <= x < len(image) else "0"])
                 for x in board.cells}
        head, q, port = len(program), 2, board.entries[1]
        wires, choices = board.wires, self.paths
        moves = calls = events = releases = 0
        while True:
            bank = banks[head]
            for _ in range(LIMIT):
                site = port >> 1
                paths = choices[port & 1][bank[site]]
                bank[site], channel, length, tips = paths[calls % len(paths)]
                events += length
                releases += tips
                calls += 1
                port = wires[site][channel]
                if port >= BOUNDARY:
                    break
            else:
                raise ValueError("cell visit budget exhausted")
            check(calls <= 100_000_000, "board visit budget exhausted")
            edge = board.links[head - board.lo][port - BOUNDARY]
            check(edge != "overflow", "board overflow")
            if edge == "halt":
                # Decode every bit of every bank, retaining pending helpers
                # until the final observation. A noncanonical bank fails.
                bits = bytes.maketrans(bytes(range(len(self.states))),
                                       bytes(int(s[1]) for s in self.states))
                tape = "".join(board.symbol[bytes(banks[x]).translate(bits)] for x in board.cells)
                check(tape[:-board.lo] == "0" * (-board.lo), "negative data")
                record = moves, calls, head, q, tape[-board.lo:].rstrip("0")
                # In this run only visits can advance the local helpers.
                # Their outstanding contacts explain the entire difference
                # from two contacts per S and twelve per T (two tips).
                debts = bytes.maketrans(bytes(range(len(self.states))),
                                        bytes(replay.DEBT[s[0]] for s in self.states))
                due = sum(sum(bank.translate(debts)) for bank in banks.values())
                check(events + due == 2*calls + 5*releases, "work imbalance")
                return record, events, releases, due
            head, q, port = edge
            moves += 1

    def check_case(self, label, program, data):
        record, events, tips, due = self.execute(program, data)
        reference = self.board.execute(program, data)[:5]
        check(record == reference, f"mismatched board {label}")
        print(f"{label:10} {record[0]:7,} moves  {record[1]:11,} calls  "
              f"{events:13,} events  {tips:11,} tips  {due:9,} pending", flush=True)
        return record


def main():
    graph = parse(locate(None))
    program, data, _ = examples.encode(((1,), (1, 2), None), (1, 1, 1))
    result = Line(examples.Board(graph, -8, 64)).check_case("Book", program, data)
    check(result == (1929, 2073948, 47, 3, program.ljust(48, "0") + "yAAAA"), "book output")
    line = Line(examples.Board(graph, -8, 384))
    for inv, op in enumerate(("ID", "NOT")):
        for x, symbol in enumerate((examples.H, examples.J)):
            program, data, sizes = examples.encode(examples.boolean_program(inv), (symbol, examples.B))
            result = line.check_case(f"{op}({x})", program, data)
            suffix = result[4][len(program):].lstrip("0")
            check(examples.decode_bit(suffix, sizes) == x ^ inv, "incorrect Boolean result")
    print("All five complete terminal records agree. Event counts use one deterministic schedule.")


if __name__ == "__main__":
    main()
