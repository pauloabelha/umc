# Short-word and explicit-halt boundaries of the pinned Minsky table

The same fixed four-rule source as the three-cycle witness, tested over every
word of length 0–4 (341 rows). This is a frozen bounded experiment, not a
proof about all sources or about marble hardware.

| Initial source case | Count | First positive abstract observation |
| --- | ---: | --- |
| At least two symbols, ordinary head | 252 | Exact ready image agrees with independent delete-two/append |
| At least two symbols, halt head | 84 | Undefined instruction before another exact ready image |
| Ordinary singleton | 3 | Neither boundary observed in 5,000 steps |
| Halt singleton | 1 | Neither boundary observed in 5,000 steps |
| Empty | 1 | Outside the encoder domain |

A halt-letter-first convention says singleton 3 halts explicitly. A length-
first convention says all singletons are short. Neither licenses identifying
these starting states with the machine's explicit halt: the pinned encoder
admits each singleton but the tested execution does not reach an undefined
instruction within the cap. A bound is not a divergence proof. Empty input
is unsupported, not malformed machine tape accidentally recognized as halt.

For an exact restricted invariant, a tag source whose initially ready queue
has at least two symbols and whose ordinary productions all have length at
least two cannot produce a singleton via a nonterminal source step:
deleting two and appending at least two never decreases length. This only
excludes the boundary; it does not prove such a subclass universal or prove
machine correspondence. Our tested rule set includes a one-letter production,
so one-step success can lead *into* the unresolved singleton case. Any
general proof needs either an explicit short-word mechanism or a justified
restriction plus a reduction preserving output and termination.

```sh
sha256sum -c frozen.sha256
PYTHONDONTWRITEBYTECODE=1 python3 verify.py /path/to/umc | cmp - <(gzip -dc receipt.json.gz)
```

The deterministic compressed archive `receipt.json.gz` expands to the same
JSON; a compact checkout can use `gzip -dc receipt.json.gz` as the reference.
