#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../.env"

# 0) kill any old QEMU
pkill -f qemu-system-aarch64 2>/dev/null || true
sleep 0.5

# 1) locate latest build
OUT=$(ls -d ${OUT_ROOT}/* 2>/dev/null | tail -n1) || { echo "No build. Run scripts/build.sh"; exit 1; }
IMG="${OUT}/image/loader.img"
LOG="${OUT}/serial.log"
PID_FILE="${OUT}/qemu.pid"
META="${OUT}/host_timing.meta"

[ -f "${IMG}" ] || { echo "No loader.img in ${OUT}"; exit 1; }
: > "${LOG}"
rm -f "${PID_FILE}" "${META}"

# 2) choose QEMU command (same as run.sh for aarch64)
if [ "${PLATFORM:-qemu_virt_aarch64}" = "qemu_virt_aarch64" ]; then
  CMD=${QEMU_AARCH64:-"qemu-system-aarch64 -machine virt,virtualization=on,gic-version=2 -cpu cortex-a53 -m 1536 -nographic -serial mon:stdio"}
  CMD="$CMD -device loader,file=\"${IMG}\",addr=0x70000000,cpu-num=0"
else
  CMD=${QEMU_X86_64:-"qemu-system-x86_64 -cpu qemu64 -m 1024 -nographic -serial mon:stdio"}
  CMD="$CMD -kernel \"${IMG}\""
fi

# 3) launch QEMU in the background, direct serial to LOG
( eval ${CMD} > "${LOG}" 2>&1 & echo $! > "${PID_FILE}" )
PID=$(cat "${PID_FILE}")
echo "[QEMU] started pid=${PID}"

# 4) watch the log with dumb polling
TIMEOUT_SEC="${TIMEOUT_SEC:-60}"
deadline=$(( $(date +%s) + TIMEOUT_SEC ))

now_ns() { date +%s%N; }

start_ns=0
end_ns=0
reason="timeout"

while true; do
  # mark when client starts (if ever)
  if [ "${start_ns}" -eq 0 ] && grep -q '\[client] start' "${LOG}" 2>/dev/null; then
    start_ns=$(now_ns)
  fi

  # success case: client finished
  if grep -q '\[client] done' "${LOG}" 2>/dev/null; then
    [ "${start_ns}" -eq 0 ] && start_ns=$(now_ns)
    end_ns=$(now_ns)
    reason="sentinel"
    break
  fi

  # failure case: kernel died
  if grep -Eq 'KERNEL DATA ABORT|halting\.\.\.|Kernel entry via Interrupt' "${LOG}" 2>/dev/null; then
    [ "${start_ns}" -eq 0 ] && start_ns=$(now_ns)
    end_ns=$(now_ns)
    reason="kernel_abort"
    break
  fi

  # timeout
  if [ "$(date +%s)" -ge "${deadline}" ]; then
    [ "${start_ns}" -eq 0 ] && start_ns=$(now_ns)
    end_ns=$(now_ns)
    reason="timeout"
    break
  fi

  sleep 1
done

# 5) write meta file
cat > "${META}" <<METAEOF
start_ns=${start_ns}
end_ns=${end_ns}
reason=${reason}
METAEOF
echo "[OK] wrote ${META}"

# 6) stop QEMU
if kill "${PID}" 2>/dev/null; then
  echo "[QEMU] stopped"
fi
rm -f "${PID_FILE}"
