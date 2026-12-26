#!/usr/bin/env bash
# Run a Delft3D FM model folder inside the container.
#
# Usage:
#   run_model.sh <model_dir> <dimr|dflowfm> <input_file> [threads] [extra args...]
#
# Examples:
#   ./run_model.sh ./my_model dimr dimr_config.xml 4
#   ./run_model.sh ./my_model dflowfm FlowFM.mdu 4
#
# Environment:
#   DELFT3D_IMAGE   image to use (default: ghcr.io/shriar/delft3dfm-container:2026.02)
#   CONTAINER_ENGINE podman or docker (default: podman if available, else docker)
#   DELFT3D_SHM     shared-memory size for coupled runs (default: 4g)

set -euo pipefail

usage() {
  echo "Usage: ${0##*/} <model_dir> <dimr|dflowfm> <input_file> [threads] [extra args...]" >&2
  exit 1
}

[ "$#" -ge 3 ] || usage
MODEL_DIR="$1"
KIND="$2"
INPUT="$3"
THREADS="${4:-${OMP_NUM_THREADS:-4}}"
if [ "$#" -ge 4 ]; then shift 4; else shift "$#"; fi
EXTRA=("$@")

[ -d "$MODEL_DIR" ] || { echo "ERROR: model directory not found: $MODEL_DIR" >&2; exit 1; }
MODEL_DIR="$(cd "$MODEL_DIR" && pwd)"
[ -f "$MODEL_DIR/$INPUT" ] || { echo "ERROR: input file not found: $MODEL_DIR/$INPUT" >&2; exit 1; }

if [ -n "${CONTAINER_ENGINE:-}" ]; then
  ENGINE="$CONTAINER_ENGINE"
elif command -v podman >/dev/null 2>&1; then
  ENGINE="$(command -v podman)"
elif command -v docker >/dev/null 2>&1; then
  ENGINE="$(command -v docker)"
else
  echo "ERROR: neither podman nor docker found in PATH" >&2
  exit 1
fi

IMAGE="${DELFT3D_IMAGE:-ghcr.io/shriar/delft3dfm-container:2026.02}"
SHM="${DELFT3D_SHM:-4g}"

case "$KIND" in
  dimr)
    CMD=(/delft3d/bin/run_dimr.sh -m "$INPUT" "${EXTRA[@]}")
    ;;
  dflowfm)
    CMD=(/delft3d/bin/run_dflowfm.sh "$INPUT" -t "$THREADS" "${EXTRA[@]}")
    ;;
  *)
    usage
    ;;
esac

exec "$ENGINE" run --rm --network=none --shm-size="$SHM" \
  -v "$MODEL_DIR:/work" -w /work \
  -e "OMP_NUM_THREADS=$THREADS" \
  "$IMAGE" "${CMD[@]}"
