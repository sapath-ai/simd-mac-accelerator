#!/usr/bin/env bash
# =============================================================================
# run_synth.sh — Run Yosys synthesis for all MAC designs
# Usage: ./scripts/run_synth.sh
# =============================================================================

set -e

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "=============================================="
echo "  SIMD MAC Accelerator — Synthesis Runner"
echo "  Target: SkyWater Sky130 130nm"
echo "=============================================="
echo ""

# ----------------------------------------------------------
# v1: Pipelined Scalar MAC
# ----------------------------------------------------------
echo "[1/2] Synthesizing v1: pipelined_mac..."
cd "$REPO_ROOT"
yosys synthesis/synth_mac.ys 2>&1 | tail -20
echo "[✓] v1 synthesis complete. Report: synthesis/reports/mac_synthesis.txt"
echo ""

# ----------------------------------------------------------
# v2: 4-Wide SIMD Vector MAC
# ----------------------------------------------------------
echo "[2/2] Synthesizing v2: vector_mac_4wide..."
yosys synthesis/synth_vector_mac.ys 2>&1 | tail -20
echo "[✓] v2 synthesis complete. Report: synthesis/reports/vector_mac_synthesis.txt"
echo ""

# ----------------------------------------------------------
# Summary
# ----------------------------------------------------------
echo "=============================================="
echo "  Synthesis Summary"
echo "----------------------------------------------"
echo "  v1 cell count: $(grep 'Number of cells' synthesis/reports/mac_synthesis.txt | awk '{print $NF}')"
echo "  v2 cell count: $(grep 'Number of cells' synthesis/reports/vector_mac_synthesis.txt | awk '{print $NF}')"
echo "  Speedup: 4× (4 MACs/cycle vs 1 MAC/cycle)"
echo "=============================================="
