#!/usr/bin/env bash
set -euo pipefail
pkill -9 qemu-system-aarch64 2>/dev/null || true
echo "[QEMU] stopped"
