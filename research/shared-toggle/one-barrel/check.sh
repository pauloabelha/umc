#!/usr/bin/env bash
# Local traces, full helper state graphs, direct programs and fixed-line runs.
set -euo pipefail
cd "$(dirname "$0")"
export PYTHONDONTWRITEBYTECODE=1
python3 replay.py
python3 many.py
python3 onephase-audit/check_return_maps.py
(
    cd ../universality
    lake build >/dev/null
    lake env lean -DwarningAsError=true ../one-barrel/Counter.lean
    bridgeDir="$(mktemp -d)"
    trap 'rm -rf "$bridgeDir"' EXIT
    (cd ../one-barrel; lean -DwarningAsError=true -o "$bridgeDir/SorterNecessity.olean" SorterNecessity.lean)
    lake env bash -c 'LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true ../one-barrel/SorterCorrespondence.lean' _ "$bridgeDir"
    lake env bash -c 'cd ../one-barrel; LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true -o "$1/FirstDiscriminator.olean" FirstDiscriminator.lean' _ "$bridgeDir"
    lake env bash -c 'cd ../one-barrel; LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true -o "$1/PhaseRace.olean" PhaseRace.lean' _ "$bridgeDir"
    lake env bash -c 'cd ../one-barrel; LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true -o "$1/PhaseRoutes.olean" PhaseRoutes.lean' _ "$bridgeDir"
    lake env bash -c 'cd ../one-barrel; LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true -o "$1/ControlPhase.olean" ControlPhase.lean' _ "$bridgeDir"
    lake env bash -c 'cd ../one-barrel; LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true -o "$1/OnePhaseReplay.olean" OnePhaseReplay.lean' _ "$bridgeDir"
    lake env bash -c 'LEAN_PATH="$1:$LEAN_PATH" lean -DwarningAsError=true ../one-barrel/OnePhaseRoutes.lean' _ "$bridgeDir"
    lake env lean -DwarningAsError=true --run ../one-barrel/DirectDemo.lean
)
python3 line.py
