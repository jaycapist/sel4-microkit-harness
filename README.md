# seL4 Microkit Harness (Raspberry Pi / QEMU AArch64)

## Overview

This repo sets up a reproducible harness for running a simple
Microkit-based client–server system under QEMU (AArch64) and collecting
timing data.

The current configuration targets:

- **Board**: \`qemu_virt_aarch64\`
- **Environment**: Raspberry Pi running Debian (aarch64)
- **Components**:
  - \`client\`: sends notifications and participates in ping–pong with the server
  - \`server\`: receives/sends notifications
  - \`logger\`: present for the extended 3-component design (not in base timing harness)
- **Harness scripts**:
  - \`scripts/build.sh\` – build Microkit PDs + loader image
  - \`scripts/run.sh\` – run QEMU interactively (shows serial output)
  - \`scripts/run_and_time.sh\` – run QEMU non-interactively and record host timing
  - \`scripts/capture_logs.sh\` – parse output, write \`results.csv\` and \`results.png\`
  - \`scripts/stop.sh\` – kill QEMU if it’s still running
  - \`scripts/clean.sh\` – wipe \`out/\` artefacts

Outputs are archived under \`out/YYYYMMDD-HHMM/\`.

---

## Prerequisites

On the Pi (or other Linux box) you need:

- \`clang\`, \`lld\`, \`llvm\`, \`make\`, \`python3\`, \`gnuplot\`, \`qemu-system-aarch64\`
- This Microkit SDK drop under \`sdk/\`
- POSIX shell tools: \`bash\`, \`sed\`, \`grep\`, \`perl\`, \`awk\`

Typical Debian/Ubuntu packages (names may vary):

- \`qemu-system-arm\`, \`clang\`, \`lld\`, \`llvm\`, \`python3\`,
  \`python3-matplotlib\`, \`gnuplot\`, \`git\`

---

## Directory Layout

- \`apps/hello/\` – trivial “hello world” PD (used initially to prove toolchain + serial)
- \`apps/client/\` – client PD:
  - prints \`[client] start\`
  - runs a notification ping–pong with the server
  - used as the place to add timing logic (e.g., RDTSC / CLOCK_MONOTONIC_RAW equivalent)
- \`apps/server/\` – server PD that prints \`[server] start\` and responds to notifications
- \`apps/logger/\` – logger PD (for the 3-component client–server–logger setup)
- \`apps/common/shared.h\` – shared definitions (channels, message layout, etc.)
- \`sys/system.xml\` – Microkit system description (PDs, channels, memory)
- \`sys/microkit.toml\` – board/config selection for the SDK
- \`scripts/*.sh\` – build / run / timing / clean harness
- \`out/YYYYMMDD-HHMM/\` – build artefacts and results (created by scripts)

---

## One-command build + run + measure

From the repo root, the full harness is:

```bash
./scripts/clean.sh          # optional: wipe old out/
./scripts/build.sh          # build PDs and loader image
./scripts/run_and_time.sh   # run QEMU and record host timing
./scripts/capture_logs.sh   # parse logs, write results.csv + results.png
