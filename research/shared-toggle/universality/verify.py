#!/usr/bin/env python3
"""Rebuild the UMC simulation proofs in a fresh directory, then audit the graph.

Requires Python 3.9+ and Lean 4.24.0 on PATH. No third-party Python packages.
    python3 verify.py --jobs 3 --examples
    python3 verify.py --fetch
Both modes check the same pinned upstream sources. Windows line endings are
converted to LF before hashing and compiling. The source checkout supplies Lean files only.
To run a few independent kernel checks concurrently, add --jobs 2 if RAM allows.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from graphlib import TopologicalSorter
from hashlib import sha256
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from urllib.request import urlopen

HERE = Path(__file__).resolve().parent
PIN = "321bb4a1b595c6152452d34c6d5195d9fde00478"
ROOT = "research/shared-toggle"
RAW = f"https://raw.githubusercontent.com/pauloabelha/umc/{PIN}/{ROOT}/"
VERSION = "4.24.0"
# Upstream files in dependency order. Native.lean is deliberately excluded.
HASHES = {
    "minsky-cell-lean/Core.lean": "6a8c06b36f95c49c5a7e6d08bedb7873c229f29e6ecddff287ce24ad1706517d",
    "minsky-cell-lean/Graph.lean": "a61dfc8e52e8540763134a6cf32eab715d16340746450b4f5e38e153953864ed",
    "minsky-cell-lean/Fixture.lean": "3281ecf0e06fe43600e11f810f5e5d94779d93640a22e172817f453d5fade7cf",
    "minsky-cell-lean/Arcs/A00.lean": "668c70016a9d22f565565cb3ef7d8859acae9a0705b73f79533ac60a2ffaeffd",
    "minsky-cell-lean/Arcs/A01.lean": "f884aa482cdf90082a5feeeae5057712bf46a0b70c2ea8d123ebf9f13302833f",
    "minsky-cell-lean/Arcs/A02.lean": "7af0e2a6eb3393fcce94120f6c773199e75448d5014ef651ecd9cae7d1ff55b5",
    "minsky-cell-lean/Arcs/A03.lean": "1a78c893dd7ba699d9c9eaad27f6eb5b28a5f06bd940e07e14bf61f235d5bcd3",
    "minsky-cell-lean/Arcs/A04.lean": "b2fe5dbffb4612ff849c4ead8e49ca39b3d5ea30d2c10898240e7227697be18c",
    "minsky-cell-lean/Arcs/A05.lean": "bef90e411105afe923cae07da81018bb506a2ab26837a67acce72c13ee1ec169",
    "minsky-cell-lean/Arcs/A06.lean": "97b848bc2ff8454c8419cf5731b864d03049575306bdf78f2fed3785ebdf6d5e",
    "minsky-cell-lean/Arcs/A07.lean": "d9196437b26c07fb06a664eaf7a78b21242b5a073ca6a053c7fdedbaf354b22f",
    "minsky-cell-lean/Arcs/A08.lean": "af880e74cd9b1fd40729d4772a8dac4ae1aad9db870dace986aafc9355624cdf",
    "minsky-cell-lean/Arcs/A09.lean": "5e819c45eeab1946041da5a0429a8ee4982dd3bd6ba7a590c016a6f2c849d522",
    "minsky-cell-lean/Arcs/A10.lean": "4639294da00060a043965aaf8b00f2bdc22e8e29cf133f281a4d34fd4d385478",
    "minsky-cell-lean/Arcs/A11.lean": "0121f84c3d791aae00ff2391902443b92f22402322762ca3d93a863b98b2c145",
    "minsky-cell-lean/Arcs/A12.lean": "52175421bd5740ffc8ab31dd896cad5f44af7dc562d1e531df3d31f14384516a",
    "minsky-cell-lean/Arcs/A13.lean": "da0e7dfa7ff1b6e0edfc1c15a91681160dfa3b87d1dbe2fee67195ee6904d750",
    "minsky-cell-lean/Arcs/A14.lean": "06dfa7481e97f9f620e080ca8087e3f6d1a69f2dd8fc7b4590c13e82d8a1da40",
    "minsky-cell-lean/Arcs/A15.lean": "cfd75715721b93bbf8a271b205b6b4402586de68763a8ad6ce8545d92fe635e7",
    "minsky-cell-lean/Arcs/A16.lean": "80157bfd766be65857b39327fd32269c0e779a1468f3e423153de106326d867c",
    "minsky-cell-lean/Arcs/A17.lean": "c370ce64f691679b4456df069241fa020d2a1f260f55e0c5e4f0a8fa31fbe448",
    "minsky-cell-lean/Arcs/A18.lean": "c02a79ff046a0b2fb8958e00172e93dba1ec9176178aa4edcd31ee4377b3caa6",
    "minsky-cell-lean/Arcs/A19.lean": "a2c29f166515590a06e849d0b42bc97b1378df6fc19387196c8703ea664623ba",
    "minsky-cell-lean/Arcs/A20.lean": "0fe32e49425d470a257ca01824569b143f66bd61a62c37940c895d4a0eda6df5",
    "minsky-cell-lean/Arcs/A21.lean": "31cfb8e339630d3d1590793f2a4649622d579e96e64dc8620db6ff7f60004551",
    "minsky-cell-lean/Arcs/A22.lean": "3308f2dfd8e3d89ff867d1fef508ad9a674240d6c93f31f5413461eab7c1b016",
    "minsky-cell-lean/Arcs/A23.lean": "db8563db35d3cbbed73a526e7176ad03752d29c8b9bf5904a2fa307b7a400961",
    "minsky-cell-lean/Arcs/A24.lean": "be1bce5b012349cefc03756f1b554cd30b8f80f9b6c20e94d7d47eeaf79aec9f",
    "minsky-cell-lean/Arcs/A25.lean": "23bcf999bf5289c4805c2baeccd26e905878bde0100a39bd2fa38ddd6dfd53f0",
    "minsky-cell-lean/Arcs/A26.lean": "4bb20274014979945b9d96ea0632b0dfae436040e1538fd380366b196cf706bd",
    "minsky-cell-lean/Arcs/A27.lean": "df7e69ca747bbee54920486590b1dde9d2aa825ff535a0841404979e943e4fea",
    "minsky-cell-lean/Check.lean": "8f697586048f396b97cd6244c9ba936a8300daae6b7e7b0c9de67a7a35e1adeb",
    "fixed-neighbor/Neighbor.lean": "f316c56384c57ccab80ab482e69742c9cc6d6813e2e56f176059ab707edba0b4",
    "fixed-neighbor/MinskyNeighbor.lean": "45998a44dde23bbd440f0b440c58e7fbed83170f123b21ab6d85c258c785246b",
    "fixed-neighbor/Signed.lean": "4e5a8d0f50a13c5a1bcbab1268d8df970c3eecbf166353e5b826163742d54ab2",
    "signed-prefix/Replay.lean": "ba5c3eb9ba9b1a334de014162dbfa0eef233e6a4052e4a99e45643d1e341f15b",
    "signed-prefix/Prefix.lean": "82c0b1a070ed7c669b618eefbe95b4f91a8992e213098583d6b09a9ad05828a7",
    "signed-prefix/Capacity.lean": "eed10c067eefe663c4573cab8b747aae4f51ed32af1a414e4b17637cac65c925",
    "signed-prefix/Witness.lean": "1812c3fe5093add79d4a4f243c54de888319642c859d7e39f26c701857a39938",
}
# Reviewed split of the historical Prefix.lean into a generic path module
# and the Minsky-specific replay module. These two sources are supplied by
# the current checkout in both local and --fetch modes; other sources
# remain byte-pinned to the historical commit above.
REFACTORED = {
    "signed-prefix/PrimitiveTrace.lean": "e14558c68af6ca0ea6a45a5321f070492b4747589d6245f45294e77613471267",
    "signed-prefix/Prefix.lean": "bcfea9526f3672a9869e3f3cafc1e5ea744cff26390bba2f2ceffb0023fb4e37",
}

# Each of these modules must be present even when it is not imported by another.
EXTENSIONS = {
    "Transfer", "Reflection", "Exact", "Unbounded", "Universality", "Fault",
    "Terminal", "PassageCore", "Passage", "Tag", "BinaryMachine", "OrdinaryTape", "Binary", "BinaryTape", "Book", "CockeMachine",
    "Codes", "Copy", "Decode", "Drain", "ExactMinsky", "Examples", "Finish", "Full",
    "Interpret", "Line", "Origin", "Paths", "Read", "Select", "Sound",
    "UniversalRead", "Bands", "Lanes", "Window", "Deps", "Direct", "Design", "Dispatch", "Flag",
    "Footprint", "Writers", "OneArm", "OneArmNetwork",
    "Balance", "Load", "OneBarrel", "OneBarrelBatch", "OneBarrelCapacity", "OneBarrelSimulation", "OneBarrelDirect", "OneBarrelFixed", "OneBarrelNetwork", "Selector", "SelectorFlow",
    "BatchSize", "Relay", "RelayNetwork", "Distribution", "BatchRelay",
}
MAIN = "FixedNeighbor.SignedReplay.main_theorem"
CRITICAL = {
    "Direct.Writers.two_writers", "Direct.Writers.readout", "Direct.footprint", "Direct.siteAt_inj",
    "Direct.wire_live", "Direct.live_steps", "Direct.siteAt_valid",
    MAIN,
    "Direct.universal", "Direct.divergence", "Direct.terminal_exact", "Direct.instruction_exact",
    "MarbleRelay.OneBarrel.pair_terminal_exact", "MarbleRelay.OneBarrel.pair_progress",
    "Direct.call_exact", "Direct.set_trace", "Direct.ask_trace", "Direct.set_ok",
    "Direct.ask_ok", "Direct.transaction", "Direct.cost", "Direct.reflect", "Direct.stop",
    "allArcs", "cellContract", "FixedNeighbor.first_exit_substitution",
    "FixedNeighbor.minsky_cell_frame", "FixedNeighbor.signed_transaction",
    "UMCFault.recurrent", "UMCFault.never_exits", "UMCFault.cleanup",
    "UMCFault.fifth", "UMCFault.seventh_intact",
    "_private.Fault.0.UMCFault.enter_check", "_private.Fault.0.UMCFault.loop_check",
    "_private.Interpret.0.Seven.pass_second",
} | {f"arc{i}" for i in range(28)} | {
    "FixedNeighbor.SignedReplay." + name for name in (
        "signed_source_step", "replay_prefix", "replay_to_terminal",
        "finite_prefix_with_inscription", "readSymbol_initial", "halt_transfer",
        "halt_write", "readTape_after_prefix",
        "reflect_halt", "board_halt_iff", "exact_tape", "stable_tape",
        "unbounded_transaction", "unbounded_prefix", "unbounded_halt",
        "unbounded_reflect", "unbounded_tape", "source_nonhalting_iff_arbitrarily_long_traces",
        "BoardResult.extend", "boards_agree", "reuse_encoding", "same_interpreter",
        "TerminalSweep.sweep", "TerminalSweep.preserved",
        "TerminalSweep.terminal_run", "TerminalSweep.terminal_marble",
        "Passage.project", "Passage.board_iff",
    )
} | {
    "Cocke." + name for name in (
        "drain", "drain_head", "drain_shift", "macro_step", "macro_trace", "macro_halt",
        "decode_payload", "decode_iff", "payload_stable", "Ordinary.Matches.step",
        "Ordinary.Matches.unique", "Ordinary.matches_encode",
        "Ordinary.trace_iff", "Ordinary.halt_iff", "Ordinary.encode_unique",
    )
} | {
    "Seven." + name for name in (
        "code_injective", "locate", "code_state", "sweep", "copy", "finish",
        "run_to_answer", "pair_path", "interpret", "shift_cancel", "shift_result",
        "unshift_result", "recover_ok", "select", "tape_inside", "tape_outside",
        "wordImage_finite", "cfg_halt", "Path.sound", "sample_tape", "board_contains",
        "sample_board", "same_inlet", "reflect_program", "writes_answer", "reads_answer",
        "output_at", "table_domain", "fixed_start", "simulate", "reflect", "halting",
        "divergence", "window", "readUniversal_ok", "Examples.two_programs",
        "Examples.no_halt", "canonical", "universal", "finite_universal",
    )
} | {
    "MarbleRelay." + name for name in (
        "threshold_exact", "pairs", "halve", "odd_delivery", "batch",
        "alternates", "check", "sound", "relay", "passage", "project", "observe",
        "distribute_many", "Batch.release", "Batch.three_loads", "Batch.additive_exact", "Batch.routed", "Batch.restored", "Batch.same",
        "Batch.network", "Batch.design", "Batch.universal",
        "live", "board_iff", "extend", "universal", "finite_universal", "direct",
    )
} | {
    "SingleSpout.prefix_bound", "SingleSpout.excess", "SingleSpout.no_shared",
} | {
    "MarbleRelay.Selector." + name for name in (
        "cycle", "count", "period", "select_one", "Flow.all_schedules", "Flow.all_orders",
        "Flow.selection_last", "Flow.exact_orders", "Flow.linear_work", "Flow.Drains.suffix",
        "Flow.Drains.completion", "Flow.Drains.eq_of_terminal",
    )
} | {
    "MarbleRelay.OneBarrel." + name for name in (
        "meetings", "reuse_cost",
        "direction", "recover", "sound", "check", "relay", "idle_step", "home_after_two",
        "agreement", "lift", "direct_divergence", "Group.direct",
        "pair_works", "project", "observe", "live", "board_iff", "extend", "transfer",
        "universal", "finite_universal", "direct", "Group.remaining", "Group.possible",
        "capacity", "terminal", "pair_direct",
        "Group.finish", "Group.schedules", "Group.send_eq", "Group.event_eq", "Group.walk_eq",
        "Group.works", "Group.universal", "Group.additive",
    )
} | {
    "OneArm." + name for name in (
        "Height.exact_walk", "Height.correct", "Reset.exact_walk", "Reset.correct",
        "recover", "passage", "simulate", "reflect", "observe", "unbounded",
        "board_iff", "extend", "universal", "finite_universal", "direct",
        "Height.universal", "Reset.universal",
    )
} | {
    "Lanes." + name for name in (
        "separation", "parallel_sorts", "three", "factor", "boundary", "unbounded",
        "observe", "board_iff", "extend", "universal", "finite_universal", "direct",
        "Bands.gap", "Bands.project", "Bands.port_iff", "Bands.universal",
    )
}
ALLOWED = {"propext", "Quot.sound"}
REPORT = re.compile(
    r"^'([^\n]+)' (?:does not depend on any axioms|depends on axioms:\s*\[([^\]]*)\])$",
    re.MULTILINE,
)


def check(ok, message):
    if not ok:
        raise ValueError(message)


def companion(name):
    path = HERE / name
    check(path.is_file(), f"Missing companion file: {name}")
    return path


def lean_source(data):
    return re.sub(r"/-.*?-/|--[^\n]*", "", data.decode("utf-8"), flags=re.DOTALL)


def extensions(work):
    # Audit precisely the reviewed module set. Never import extra scratch files.
    names = {p.stem for p in HERE.glob("*.lean")}
    check(names == EXTENSIONS, f"Missing or unlisted Lean modules: {sorted(names ^ EXTENSIONS)}")
    graph = TopologicalSorter()
    for stem in sorted(names):
        name = stem + ".lean"
        data = companion(name).read_bytes().replace(b"\r\n", b"\n")
        stage(work, name, data)
        print(f"Extension SHA-256 {sha256(data).hexdigest()}  {name}")
        imports = re.findall(r"^\s*import\s+([\w.]+)", lean_source(data), re.MULTILINE)
        graph.add(stem, *(dep for dep in imports if dep in names))
    return list(graph.static_order())


def upstream(path, repo):
    if repo is None:
        with urlopen(RAW + path, timeout=60) as response:
            data = response.read()
    else:
        data = (repo / ROOT / path).read_bytes()
    data = data.replace(b"\r\n", b"\n")
    check(sha256(data).hexdigest() == HASHES[path],
          f"SHA-256 mismatch for {path}. Expected the file at commit {PIN}.")
    return data


def stage(work, name, data):
    # Conservative source screen, supplemented by Lean's warning and axiom checks.
    text = lean_source(data)
    bad = re.search(r"\b(?:sorry|admit|native_decide|axiom|axioms)\b",
                    re.sub(r"^\s*#print\s+axioms\b", "", text, flags=re.MULTILINE))
    check(not bad, f"Disallowed token in {name}: {bad.group() if bad else ''}")
    dest = work / name
    dest.parent.mkdir(parents=True, exist_ok=True)
    check(not dest.exists(), f"Duplicate staged file: {name}")
    dest.write_bytes(data)


def invoke(command, work):
    env = dict(os.environ, LEAN_PATH=".", ELAN_TOOLCHAIN=f"leanprover/lean4:v{VERSION}")
    result = subprocess.run(command, cwd=work, env=env, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, encoding="utf-8", errors="replace")
    check(result.returncode == 0, f"{command[-1]} exited {result.returncode}\n{result.stdout}")
    return result.stdout


def compile_module(work, name):
    target = name[:-5] + ".olean"
    command = ["lean", "-j1", "-DwarningAsError=true", "-o", target, name]
    out = invoke(command, work)
    check((work / target).is_file(), f"No output module for {name}")
    check(not re.search(r"\b(?:sorryAx|sorry|native_decide)\b", out),
          f"Unexpected proof dependency while checking {name}: {out}")
    # A missing report is a failure even when Lean exited successfully.
    requests = re.findall(r"^\s*#print\s+axioms\s+([\w.']+)",
                          lean_source((work / name).read_bytes()), re.MULTILINE)
    reports = REPORT.findall(out)
    for short in requests:
        check(any(n == short or n.endswith("." + short) for n, _ in reports),
              f"Missing axiom report in {name}: {short}")
    return "$ " + " ".join(command) + "\n" + out


def audit_reports(outputs):
    checked = {}
    for transcript in outputs:
        print(transcript, end="", flush=True)
        for name, deps in REPORT.findall(transcript):
            used = {d.strip() for d in deps.split(",") if d.strip()}
            check(used <= ALLOWED, f"Unexpected axioms in {name}: {sorted(used - ALLOWED)}")
            if re.fullmatch(r"arc\d+", name) or name in {
                "Direct.set_ok", "Direct.ask_ok", "Direct.set_trace", "Direct.ask_trace",
                "MarbleRelay.alternates", "MarbleRelay.check", "MarbleRelay.sound", "MarbleRelay.relay",
                "MarbleRelay.OneBarrel.direction", "MarbleRelay.OneBarrel.recover",
                "MarbleRelay.OneBarrel.sound", "MarbleRelay.OneBarrel.check", "MarbleRelay.OneBarrel.relay",
                "MarbleRelay.OneBarrel.idle_step", "MarbleRelay.OneBarrel.home_after_two",
                "MarbleRelay.OneBarrel.pair_works", "MarbleRelay.Batch.three_loads",
                "MarbleRelay.OneBarrel.meetings",
                "MarbleRelay.OneBarrel.reuse_cost",
            }:
                check(not used, f"Expected an axiom-free proof for {name}")
            checked[name] = used
    missing = CRITICAL - checked.keys()
    check(not missing, f"Missing axiom reports: {sorted(missing)}")
    print(f"Checked dependency reports for {len(checked)} declarations, including all "
          f"{len(CRITICAL)} required declarations.")
    print("All 28 arc proofs, five marker cases and fifteen local relay lemmas are axiom-free. Only propext and Quot.sound are allowed elsewhere.")


def build(work, repo, jobs, examples):
    print(f"UMC ideal routing | pauloabelha/umc @ {PIN}")
    print(f"Input: {'local checkout' if repo is not None else 'raw GitHub'}")
    print("Work directory: fresh temporary root. LEAN_PATH=.  Native.lean excluded.")
    print("$ lean --version")
    version = invoke(["lean", "--version"], work).strip()
    print(version)
    check(re.search(r"version " + re.escape(VERSION) + r"[,)]", version),
          f"Use Lean {VERSION} on PATH.")
    modules = []
    for path in HASHES:
        if path == "signed-prefix/Prefix.lean":
            checkout = repo if repo is not None else HERE.parents[2]
            for current, digest in REFACTORED.items():
                data = (checkout / ROOT / current).read_bytes().replace(b"\r\n", b"\n")
                check(sha256(data).hexdigest() == digest, f"Refactored source SHA mismatch: {current}")
                name = current.split("/", 1)[1]
                stage(work, name, data)
                modules.append(name)
            continue
        name = path.split("/", 1)[1]
        stage(work, name, upstream(path, repo))
        modules.append(name)
    print(f"SHA-256 check passed for {len(HASHES)-1} historical and {len(REFACTORED)} refactored Lean files (LF).")
    before = modules.index("Arcs/A00.lean")
    after = modules.index("Check.lean")
    arcs = modules[before:after]
    check(arcs == [f"Arcs/A{i:02}.lean" for i in range(28)], "Incomplete row set")
    print(f"Independent row workers: {jobs}. Other modules run sequentially.")

    additions = extensions(work)

    def outputs():
        for name in modules[:before]:
            yield compile_module(work, name)
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            yield from pool.map(lambda name: compile_module(work, name), arcs)
        for name in modules[after:]:
            yield compile_module(work, name)
        reported = set(CRITICAL)
        for stem in additions:
            transcript = compile_module(work, stem + ".lean")
            reported.update(name for name, _ in REPORT.findall(transcript))
            yield transcript
        # Query the public results again through their compiled interfaces.
        public = sorted(n for n in reported if not n.startswith("_private."))
        query = "".join(f"import {stem}\n" for stem in additions)
        query += "".join(f"#print axioms {n}\n" for n in public)
        stage(work, "AuditMain.lean", query.encode("utf-8"))
        print("Generated AuditMain.lean:\n" + query, end="")
        result = compile_module(work, "AuditMain.lean")
        missing = set(public) - dict(REPORT.findall(result)).keys()
        check(not missing, f"Missing imported declarations: {sorted(missing)}")
        yield result

    audit_reports(outputs())
    replays = [
        ("audit.py", "Independent Python replay of the fixed graph"),
        ("flag_audit.py", "Independent Python replay of the direct marker"),
    ]
    if examples:
        replays.append(("examples.py", "Finite programs on the same staged graph"))
    for script, title in replays:
        print(f"\n{title}\n$ python3 {script} <verified-source-directory>")
        print(invoke([sys.executable, "-I", str(companion(script)), "."], work), end="")
    print("\nPASS | Lean rebuild, axiom reports and graph replay.")
    print("Scope: formal machines and ideal switch networks. Physical realization remains untested.")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sources = parser.add_mutually_exclusive_group()
    sources.add_argument("--repo", type=Path, default=HERE.parents[2],
                         help="UMC checkout (default: this repository)")
    sources.add_argument("--fetch", action="store_true", help="retrieve the pinned files from GitHub")
    parser.add_argument("--jobs", type=int, default=1, choices=range(1, 29),
                        metavar="N", help="concurrent row processes (1 to 28, default 1)")
    parser.add_argument("--examples", action="store_true",
                        help="also execute the book example and four Boolean cases on the pinned graph")
    args = parser.parse_args()
    with TemporaryDirectory(prefix="umc-lean-") as tmp:
        build(Path(tmp), None if args.fetch else args.repo, args.jobs, args.examples)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as exc:
        sys.exit(f"FAIL | {exc}")
