#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../.env"

latest=$(ls -d ${OUT_ROOT}/* 2>/dev/null | tail -n1) || { echo "No out/ dir"; exit 1; }
LOG="${latest}/serial.log"
META="${latest}/host_timing.meta"
CSV="${latest}/results.csv"
PNG="${latest}/results.png"

[ -f "$META" ] || { echo "Missing $META. Run ./scripts/run.sh and stop tailing after [client] done."; exit 1; }
START_NS=$(grep start_ns= "$META" | cut -d= -f2)
END_NS=$(grep end_ns= "$META" | cut -d= -f2)
ELAPSED_NS=$((END_NS - START_NS))

# Pull iteration count N from the client (or .env as fallback)
N=$(grep -a '^\[client\] done' "$LOG" >/dev/null && echo "${N_ITERS:-500}" || echo "${N_ITERS:-500}")

# Average RTT per iteration (nanoseconds)
if [ "$N" -gt 0 ]; then
  AVG_NS=$(python3 - <<PY
n=${N}
elapsed=${ELAPSED_NS}
print(f"{elapsed/n:.3f}")
PY
)
else
  AVG_NS=""
fi

# Write CSV (host backend: one summary row; you can extend later)
{
  echo "iter,ns,backend"
  echo "avg,${AVG_NS},host"
} > "$CSV"

# Plot a single point if avg exists
if [ -n "$AVG_NS" ]; then
gnuplot <<GP
set term pngcairo size 800,400
set output "${PNG}"
set datafile separator ","
set title "seL4 IPC RTT (host avg over ${N} iters)"
set style data points
set xlabel "summary"
set ylabel "nanoseconds"
plot "${CSV}" using 0:2 with points pointtype 7 title "avg"
GP
fi

echo "[OK] wrote ${CSV}${AVG_NS:+ and ${PNG}}"
