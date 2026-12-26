# Release v2026.02-r1 — Delft3D FM 2026.02 Linux container

Community-built Linux container of the open-source **Delft3D Flexible Mesh
2026.02**, compiled from Deltares' source tag `DIMRset_2026.02`
(commit `5a46498`) with Intel oneAPI 2024.2 (`ifx`).

## Image

- **GHCR:** `ghcr.io/shriar/delft3dfm-container:2026.02` (`:latest` too)
  ```bash
  podman pull ghcr.io/shriar/delft3dfm-container:2026.02
  ```
- **Release asset:** `delft3dfm-container-2026.02.tar.zst`
  ```bash
  sha256sum -c delft3dfm-container-2026.02.tar.zst.sha256
  zstd -d delft3dfm-container-2026.02.tar.zst
  podman load -i delft3dfm-container-2026.02.tar
  ```

Architecture: `linux/amd64`. Uncompressed image size: ~0.75 GB (base
AlmaLinux 8.10). Contains DIMR, D-Flow FM, D-Waves (SWAN), D-WAQ/WAQ tools and
FBC utilities in `/delft3d/bin`; no GUI.

## Run a model

Coupled D-Flow FM + D-Waves (DIMR):

```bash
podman run --rm --network=none --shm-size=4g \
  -v "$PWD/my_model":/work -w /work -e OMP_NUM_THREADS=4 \
  ghcr.io/shriar/delft3dfm-container:2026.02 \
  /delft3d/bin/run_dimr.sh -m dimr_config.xml
```

Standalone D-Flow FM:

```bash
podman run --rm --network=none \
  -v "$PWD/my_model":/work -w /work -e OMP_NUM_THREADS=4 \
  ghcr.io/shriar/delft3dfm-container:2026.02 \
  /delft3d/bin/run_dflowfm.sh FlowFM.mdu -t 4
```

See the [README](https://github.com/shriar/delft3dfm-container#readme) for
details, the Python helper and build instructions.

## Verified with

- Bundled `01_dflowfm_sequential` (DIMR + D-Flow FM) — passes, 4 threads
- Bundled `08_dflowfm_sequential_dwaves` (DIMR + D-Flow FM + SWAN/ESMF) — passes
- Standalone `run_dflowfm.sh f34.mdu -t 4` — passes
- Coupled 12 h D-Flow FM + D-Waves test on a 4-core laptop — 11 m 45 s wall
  (~61× real time; Waves 643 s, FlowFM 62 s)

## Source, licence and notices

- Upstream source: <https://github.com/Deltares/Delft3D> at tag
  `DIMRset_2026.02` (commit `5a4649830b1e5072caf019fb4850bbdefd9ad431`).
- Local change: `patches/0001-build-sh-fm-suite-and-jobs.patch` (build script
  only — adds the `fm-suite`/`d3d4-suite` argument cases and caps parallel
  compile jobs via `DELFT3D_BUILD_JOBS`, default 4; no engine code changes).
- Licence texts and attribution are in the image under
  `/delft3d/share/licenses/` and in the repository (`NOTICE.md`, `licenses/`).
- The image bundles Intel oneAPI runtime libraries as part of the combined
  work; see `licenses/Intel-oneAPI-runtime-notice.md`. The intermediate
  `buildtools` / `third-party-libs` images (which contain the Intel compilers)
  are not redistributed.

This is a community build, **not affiliated with or endorsed by Deltares**.
"Delft3D" is a trademark of Stichting Deltares. Provided without warranty.
