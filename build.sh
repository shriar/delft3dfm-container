#!/usr/bin/env bash
# Reproducible builder for the Delft3D FM 2026.02 Linux container.
#
# Steps:
#   1. clone Deltares/Delft3D at tag DIMRset_2026.02
#   2. apply our build.sh patch (fm-suite argument + bounded jobs)
#   3. build buildtools -> third-party-libs -> fm-suite runtime (Intel oneAPI 2024)
#   4. add notices/licences and tag the final image
#   5. smoke-test bundled examples
#
# Requirements: x86_64 Linux, Podman (or Docker), git, bash, ~40 GB free disk,
# 8 GB+ RAM, 4+ CPU cores. A full build takes roughly 1.5-3 hours on 4 cores.
#
# Environment variables (all optional):
#   WORK             build directory (default: ./.work next to this script)
#   CONTAINER_ENGINE podman or docker (default: podman if available, else docker)
#   FINAL_IMAGE      tag for the final image (default: localhost/delft3dfm:2026.02)
#   EXPORT=1         also write dist/delft3dfm-container-2026.02.tar(.zst/.sha256)
#   DELFT3D_TAG      upstream tag (default: DIMRset_2026.02)
#   DELFT3D_REPO     upstream git URL

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="${WORK:-$HERE/.work}"
IMAGE_TAG="oneapi-2024"
DELFT3D_TAG="${DELFT3D_TAG:-DIMRset_2026.02}"
DELFT3D_COMMIT="5a4649830b1e5072caf019fb4850bbdefd9ad431"
DELFT3D_URL="${DELFT3D_REPO:-https://github.com/Deltares/Delft3D.git}"
SRC="$WORK/Delft3D"
LOGS="$WORK/logs"
TMP="$WORK/tmp"
BUILDTOOLS_IMAGE="localhost/buildtools:$IMAGE_TAG"
THIRDPARTY_IMAGE="localhost/third-party-libs:$IMAGE_TAG"
UPSTREAM_IMAGE="localhost/delft3d:$IMAGE_TAG"
FINAL_IMAGE="${FINAL_IMAGE:-localhost/delft3dfm:2026.02}"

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

for tool in git "$ENGINE"; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: missing required tool: $tool" >&2; exit 1; }
done

mkdir -p "$WORK" "$LOGS" "$TMP"
# Keep Buildah/image-copy temp files on the build disk (e.g. if /tmp is small).
export TMPDIR="$TMP"

run_logged() {
  local name="$1"; shift
  echo "      -> $name  (log: $LOGS/$name.log)"
  if ! "$@" > "$LOGS/$name.log" 2>&1; then
    echo "ERROR: $name failed; last 40 lines of $LOGS/$name.log:" >&2
    tail -40 "$LOGS/$name.log" >&2
    exit 1
  fi
}

echo "==> [1/6] Fetching Deltares Delft3D $DELFT3D_TAG"
if [ ! -d "$SRC/.git" ]; then
  git clone --depth 1 --branch "$DELFT3D_TAG" "$DELFT3D_URL" "$SRC"
fi
HEAD="$(git -C "$SRC" rev-parse HEAD)"
echo "      source HEAD: $HEAD"
if [ "$HEAD" != "$DELFT3D_COMMIT" ]; then
  echo "WARNING: expected commit $DELFT3D_COMMIT for $DELFT3D_TAG, got $HEAD" >&2
fi

echo "==> [2/6] Applying build.sh patch"
PATCH="$HERE/patches/0001-build-sh-fm-suite-and-jobs.patch"
if git -C "$SRC" apply --reverse --check "$PATCH" >/dev/null 2>&1; then
  echo "      patch already applied"
else
  git -C "$SRC" apply "$PATCH"
  echo "      patch applied"
fi

echo "==> [3/6] Building buildtools ($IMAGE_TAG): Intel oneAPI 2024.2"
run_logged pull-base "$ENGINE" pull containers.deltares.nl/base_linux_containers/8-base:latest
run_logged buildtools "$ENGINE" build "$SRC" \
  -f "$SRC/ci/dockerfiles/linux/buildtools.Dockerfile" \
  -t "$BUILDTOOLS_IMAGE" \
  --build-arg INTEL_ONEAPI_VERSION=2024

echo "==> [4/6] Building third-party-libs (PETSc, ESMF, NetCDF, HDF5, PROJ, GDAL, ...)"
run_logged third-party-libs "$ENGINE" build "$SRC" \
  -f "$SRC/ci/dockerfiles/linux/third-party-libs.Dockerfile" \
  -t "$THIRDPARTY_IMAGE" \
  --build-arg BUILDTOOLS_IMAGE_URL=localhost/buildtools \
  --build-arg INTEL_ONEAPI_VERSION=2024 \
  --build-arg INTEL_FORTRAN_COMPILER=ifx \
  --build-arg DEBUG=0

echo "==> [5/6] Building Delft3D FM runtime (fm-suite, Release)"
run_logged delft3d-fm "$ENGINE" build "$SRC" \
  -f "$SRC/doc/delft3d.Dockerfile" \
  -t "$UPSTREAM_IMAGE" \
  --build-arg INTEL_ONEAPI_VERSION=2024 \
  --build-arg INTEL_FORTRAN_COMPILER=ifx \
  --build-arg BUILD_TYPE=Release \
  --build-arg CONFIGURATION=fm-suite \
  --build-arg THIRDPARTYLIBS_IMAGE_URL=localhost/third-party-libs \
  --build-arg BASE_TAG="$IMAGE_TAG"

echo "      adding notices and licence files, tagging $FINAL_IMAGE"
run_logged release-image "$ENGINE" build "$HERE" \
  -f "$HERE/container/Dockerfile.release" \
  -t "$FINAL_IMAGE" \
  --build-arg UPSTREAM_IMAGE="$UPSTREAM_IMAGE"

echo "==> [6/6] Smoke-testing bundled examples (4 threads)"
SMOKE="$WORK/smoke"
rm -rf "$SMOKE"
mkdir -p "$SMOKE"
cp -r "$SRC/examples/dflowfm/01_dflowfm_sequential" "$SMOKE/01"
cp -r "$SRC/examples/dflowfm/08_dflowfm_sequential_dwaves" "$SMOKE/08"
for ex in 01 08; do
  echo "      running example $ex ..."
  ( cd "$SMOKE/$ex" && "$ENGINE" run --rm --network=none --shm-size=4g \
      -v "$PWD":/work -w /work -e OMP_NUM_THREADS=4 \
      "$FINAL_IMAGE" /delft3d/bin/run_dimr.sh -m dimr_config.xml \
      > "$LOGS/smoke-$ex.log" 2>&1 ) || {
        echo "ERROR: smoke test $ex failed; last 40 lines:" >&2
        tail -40 "$LOGS/smoke-$ex.log" >&2
        exit 1
      }
done
echo "      smoke tests passed"

if [ "${EXPORT:-0}" = "1" ]; then
  echo "==> Exporting release archive to dist/"
  mkdir -p "$HERE/dist"
  OUT="$HERE/dist/delft3dfm-container-2026.02"
  "$ENGINE" save -o "$OUT.tar" "$FINAL_IMAGE"
  if command -v zstd >/dev/null 2>&1; then
    zstd -T0 -12 -f "$OUT.tar" -o "$OUT.tar.zst"
    rm -f "$OUT.tar"
    ( cd "$HERE/dist" && sha256sum "$(basename "$OUT").tar.zst" > "$(basename "$OUT").tar.zst.sha256" )
  else
    ( cd "$HERE/dist" && sha256sum "$(basename "$OUT").tar" > "$(basename "$OUT").tar.sha256" )
  fi
  echo "      wrote $OUT.tar.zst (or .tar) and checksum"
fi

echo
echo "Done. Final image: $FINAL_IMAGE"
echo "Try it:"
echo "  $ENGINE run --rm $FINAL_IMAGE ls /delft3d/bin"
