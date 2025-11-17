#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../.env"

OUT=$(ls -d ${OUT_ROOT}/* 2>/dev/null | tail -n1) || { echo "No build. Run scripts/build.sh"; exit 1; }
IMG="${OUT}/image/loader.img"
[ -f "${IMG}" ] || { echo "No loader.img in ${OUT}. Did the build fail?"; exit 1; }

LOG="${OUT}/serial.log"

qemu-system-aarch64 \
  -machine virt,virtualization=on,gic-version=2 \
  -cpu cortex-a53 \
  -m size=2048 \
  -display none \
  -serial file:"${LOG}" \
  -monitor none \
  -device loader,file="${IMG}",addr=0x70000000,cpu-num=0 \
  -daemonize

PID=$(pgrep -n qemu-system-aarch64 || true)
echo "[QEMU] started pid=${PID}, log=${LOG}"
echo "[TAIL] showing serial log; Ctrl+C to stop viewing"
exec tail -f "${LOG}"
