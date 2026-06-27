#!/usr/bin/env bash
# =============================================================================
# run_sim.sh — Compile and simulate all MAC designs
# Usage: ./scripts/run_sim.sh
# =============================================================================

set -e

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TB_DIR="$REPO_ROOT/tb"
SRC_DIR="$REPO_ROOT/src"
OUT_DIR="$REPO_ROOT/results/waveforms"

mkdir -p "$OUT_DIR"

echo "=============================================="
echo "  SIMD MAC Accelerator — Simulation Runner"
echo "=============================================="
echo ""

# ----------------------------------------------------------
# v1: Pipelined Scalar MAC
# ----------------------------------------------------------
echo "[1/2] Simulating v1: pipelined_mac..."
iverilog -o "$REPO_ROOT/mac_sim" \
    "$SRC_DIR/pipelined_mac.v" \
    "$TB_DIR/mac_tb.v"

cd "$REPO_ROOT"
vvp mac_sim
rm -f mac_sim

echo ""
echo "[✓] v1 simulation complete. Waveform: results/waveforms/mac.vcd"
echo ""

# ----------------------------------------------------------
# v2: 4-Wide SIMD Vector MAC
# ----------------------------------------------------------
echo "[2/2] Simulating v2: vector_mac_4wide..."
iverilog -o "$REPO_ROOT/vector_mac_sim" \
    "$SRC_DIR/vector_mac_4wide.v" \
    "$TB_DIR/vector_mac_tb.v"

vvp vector_mac_sim
rm -f vector_mac_sim

echo ""
echo "[✓] v2 simulation complete. Waveform: results/waveforms/vector_mac.vcd"
echo ""
echo "=============================================="
echo "  All simulations complete."
echo "  View waveforms: gtkwave results/waveforms/mac.vcd"
echo "=============================================="
