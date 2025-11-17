#!/usr/bin/env bash
set -euo pipefail
BOARD="qemu_virt_aarch64"
CONFIG="debug"
source "$(dirname "$0")/../.env"

stamp=$(date +%Y%m%d-%H%M)
OUT="${OUT_ROOT}/${stamp}"
mkdir -p "$OUT"/{apps/client,apps/server,apps/logger,sys,image}

SDK_BIN="${SDK_DIR}/bin"
SDK_BRD="${SDK_DIR}/board/${BOARD}/${CONFIG}"
SDK_INC="${SDK_BRD}/include"
LIB="${SDK_BRD}/lib/libmicrokit.a"
LDS="${SDK_BRD}/lib/microkit.ld"

[ -x "${SDK_BIN}/microkit" ] || { echo "ERROR: ${SDK_BIN}/microkit not found"; exit 1; }
for f in "${SDK_INC}" "${LIB}" "${LDS}"; do [ -e "$f" ] || { echo "ERROR: missing $f"; exit 1; }; done

CC="clang --target=aarch64-none-elf"
CFLAGS="-ffreestanding -fno-builtin -fno-stack-protector -fno-stack-clash-protection -fno-asynchronous-unwind-tables -fno-unwind-tables -fdata-sections -ffunction-sections -Os -I${SDK_INC} -ffreestanding -fno-builtin -fdata-sections -ffunction-sections -Os -I${SDK_INC}"
LDFLAGS="-fuse-ld=lld -nostdlib -Wl,--gc-sections"

build_pd () {
  local src="$1" out="$2"
  ${CC} ${CFLAGS} -c "${OUT}/${src}.c" -o "${OUT}/${out}.o"
  ${CC} ${LDFLAGS} -T "${LDS}" "${OUT}/${out}.o" "${LIB}" -o "${OUT}/${out}.elf"
}

# copy sources into out/ then build
cp -r apps sys "${OUT}/"
build_pd "apps/client/client"   "apps/client/client"
build_pd "apps/server/server"   "apps/server/server"
build_pd "apps/logger/logger"   "apps/logger/logger"

export PATH="${SDK_BIN}:${PATH}"
microkit --board "${BOARD}" --config "${CONFIG}" \
  --search-path "${OUT}" \
  -o "${OUT}/image/loader.img" \
  -r "${OUT}/image/report.txt" \
  "${OUT}/sys/system.xml"

printf "BOARD=%s\nCONFIG=%s\n" "${BOARD}" "${CONFIG}" > "${OUT}/build.meta"
echo "[OK] Built -> ${OUT}"
