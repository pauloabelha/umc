"""Produce two checkable request histories for the appendix of FUN.

table[q][a] = (next state, number of arrivals at one designated exit).
A certificate reports the score of left minus the score of right. If
unbounded, both words go home and their gap grows under repetition.
Otherwise the gap is the largest possible for any pair of anagrams.
"""

from collections import deque
from dataclasses import dataclass
from itertools import combinations

Word = tuple[int, ...]


@dataclass(frozen=True)
class Certificate:
    unbounded: bool
    left: Word
    right: Word
    gap: int
    inspected: int


@dataclass(frozen=True)
class Edge:
    p: int
    q: int
    left: Word
    right: Word
    gap: int

    def reverse(self):
        return Edge(self.q, self.p, self.right, self.left, -self.gap)

    def extend(self, table, a, b):
        p, x = table[self.p][a]
        q, y = table[self.q][b]
        return Edge(p, q, self.left + (a,), self.right + (b,), self.gap + x - y)


def routes(table, start, backwards=False):
    """Shortest words from the start, or shortest returns to it."""
    graph = [[] for _ in table]
    for p, row in enumerate(table):
        for a, (q, _) in enumerate(row):
            if backwards:
                graph[q].append((p, a))
            else:
                graph[p].append((q, a))
    words = {start: ()}
    todo = deque([start])
    while todo:
        p = todo.popleft()
        for q, a in graph[p]:
            if q not in words:
                words[q] = (a,) + words[p] if backwards else words[p] + (a,)
                todo.append(q)
    if len(words) != len(table):
        raise ValueError("the table must be strongly connected")
    return words


def paths(tree, root):
    """The unique paths from root and their signed weights."""
    path = {root: ()}
    weight = {root: 0}
    todo = [root]
    while todo:
        p = todo.pop()
        for edge in tree[p]:
            if edge.q not in path:
                path[edge.q] = path[p] + (edge,)
                weight[edge.q] = weight[p] + edge.gap
                todo.append(edge.q)
    return path, weight


def join(path, home):
    """For comparisons (x,y) at p,q and (u,v) at q,r use (uRx,yRv).

    Both copies of R run from q to the start, so its score cancels.
    The combined comparison ends at p,r and has the sum of the gaps.
    """
    first, *rest = path
    x, y = first.left, first.right
    for edge in rest:
        back = home[edge.p]
        x, y = edge.left + back + x, y + back + edge.right
    return x, y


def analyse(table, start=0):
    """Find a repeating comparison or an exact finite maximum in polynomial time."""
    n = len(table)
    if not isinstance(start, int) or not 0 <= start < n:
        raise ValueError("missing start state")
    k = len(table[0])
    for row in table:
        if len(row) != k:
            raise ValueError("every state must accept all requests")
        for q, g in row:
            if not isinstance(q, int) or not 0 <= q < n or not isinstance(g, int) or g < 0:
                raise ValueError("invalid transition or exit count")
    out = routes(table, start)
    home = routes(table, start, backwards=True)
    tree = [[] for _ in table]
    todo = deque()
    for p, word in out.items():
        same = Edge(p, p, word, word, 0)
        for a, b in combinations(range(k), 2):
            todo.append(same.extend(table, a, b).extend(table, b, a))

    inspected = 0
    while todo:
        edge = todo.popleft()
        inspected += 1
        p, q = edge.p, edge.q
        path, weight = paths(tree, q)
        if p not in path:
            # Only the n-1 possible joins generate new work. The reversed
            # edge would generate exactly the reversed comparisons.
            tree[p].append(edge)
            tree[q].append(edge.reverse())
            for a in range(k):
                todo.append(edge.extend(table, a, a))
        elif edge.gap + weight[p] != 0:
            # Traverse p -> q and then the unique tree path q -> p.
            gap = edge.gap + weight[p]
            x, y = join((edge,) + path[p], home)
            if gap < 0:
                x, y = y, x
            return Certificate(True, x + home[p], y + home[p], abs(gap), inspected)

    # Every adjacent swap with arbitrary common suffix now has the weight
    # of its tree path. A sequence of swaps telescopes along those paths.
    best = Certificate(False, (), (), 0, inspected)
    for p in range(n):
        path, weight = paths(tree, p)
        q = max(weight, key=weight.get)
        if weight[q] > best.gap:
            x, y = join(path[q], home)
            best = Certificate(False, x, y, weight[q], inspected)
    return best
