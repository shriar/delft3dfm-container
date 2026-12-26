# Delft3D FM 2026.02 — Linux container

Community-built, self-contained Linux container image of the open-source
**Delft3D Flexible Mesh (Delft3D FM)** modelling suite, compiled from Deltares'
public source code at tag
[`DIMRset_2026.02`](https://github.com/Deltares/Delft3D/releases/tag/DIMRset_2026.02)
(commit `5a46498`).

- **Image:** `ghcr.io/shriar/delft3dfm-container:2026.02` (also `:latest`) — linux/amd64, ~0.75 GB
- **Contents:** DIMR, D-Flow FM (hydrodynamics, sediment transport, morphology),
  D-Waves (SWAN), D-WAQ / WAQ tools, FBC utilities — installed under `/delft3d`
- **Toolchain:** Intel oneAPI 2024.2 (`ifx`), Intel MPI 2021.13.1, MKL; base AlmaLinux 8.10
- **No GUI:** the Delft3D FM user interface is Windows-only. Prepare/export your
  model on Windows (or with Python tools), then run it here from the command line.

> **Community project.** Not affiliated with, sponsored by, or endorsed by
> Deltares. Delft3D is developed by Deltares and released under open-source
> licences — see [Licences and notices](#licences-and-notices) and
> [NOTICE.md](NOTICE.md).

---

## Quick start

### 1. Get the image

Pull from GitHub Container Registry:

```bash
podman pull ghcr.io/shriar/delft3dfm-container:2026.02
```

Or download the archive `delft3dfm-container-2026.02.tar.zst` (and its
`.sha256`) from the
[Releases](https://github.com/shriar/delft3dfm-container/releases) page,
verify, and load it:

```bash
sha256sum -c delft3dfm-container-2026.02.tar.zst.sha256
zstd -d delft3dfm-container-2026.02.tar.zst
podman load -i delft3dfm-container-2026.02.tar
```

`docker` works the same way — replace `podman` with `docker` in the commands
below.

Check the image:

```bash
podman run --rm ghcr.io/shriar/delft3dfm-container:2026.02 ls /delft3d/bin
```

### 2. Run your model

Put all model files in one folder (for example `my_model/`).

- **Coupled D-Flow FM + D-Waves** model exported from the GUI: the folder
  contains `dimr_config.xml` (or `dimr.xml`), plus the `dflowfm/` and wave
  working directories.
- **Standalone D-Flow FM** model: the folder contains `FlowFM.mdu`.

Coupled D-Flow FM + D-Waves (DIMR):

```bash
podman run --rm --network=none --shm-size=4g \
  -v "$PWD/my_model":/work -w /work \
  -e OMP_NUM_THREADS=4 \
  ghcr.io/shriar/delft3dfm-container:2026.02 \
  /delft3d/bin/run_dimr.sh -m dimr_config.xml
```

Standalone D-Flow FM:

```bash
podman run --rm --network=none \
  -v "$PWD/my_model":/work -w /work \
  -e OMP_NUM_THREADS=4 \
  ghcr.io/shriar/delft3dfm-container:2026.02 \
  /delft3d/bin/run_dflowfm.sh FlowFM.mdu -t 4
```

Or use the small wrapper in this repository:

```bash
./container/run_model.sh my_model dimr dimr_config.xml 4
./container/run_model.sh my_model dflowfm FlowFM.mdu 4
```

Notes:

- `--rm` removes the container when the run ends. All outputs are written to
  your mounted model folder, exactly as in a native run.
- `OMP_NUM_THREADS` / `-t` set the number of OpenMP threads. Use the number of
  **physical** cores (for example `4` on a 4-core laptop). More threads is not
  always faster, especially for SWAN.
- `--shm-size=4g` is recommended for coupled DIMR runs (shared-memory
  coupling); standalone FlowFM runs do not need it.
- `--network=none` is safe for offline model runs.
- Linux is **case-sensitive**: make sure the file names and paths inside
  `.mdu`, `.ext`, `.mdw`, etc. use the exact case and `/` separators. Relative
  paths are resolved from the model working directory.
- With Docker, files written by the container may be owned by `root`; use
  `--user "$(id -u):$(id -g)"` or run rootless Podman. Rootless Podman maps
  container root to your own user automatically.
- A typical 15-day coupled run can take hours; run it in the foreground, in
  `tmux`/`screen`, or via your own Python runner.

### 3. Optional: Python helpers

`tools/d3d_kernel.py` builds the `podman run ...` command for you, which is
handy if you already drive Delft3D FM from Python:

```python
import os
import subprocess
from pathlib import Path
from tools.d3d_kernel import kernel_env, kernel_cmd

run_dir = Path("my_model").resolve()
threads = 4

# coupled run: run_dir contains dimr_config.xml
env = kernel_env(os.environ, threads)
subprocess.run(
    kernel_cmd("dimr", "dimr_config.xml", run_dir, threads),
    cwd=run_dir, env=env, check=True,
)

# standalone run: run_dir contains FlowFM.mdu
# subprocess.run(
#     kernel_cmd("dflowfm", "FlowFM.mdu", run_dir, threads,
#                extra=("-t", str(threads))),
#     cwd=run_dir, env=env, check=True,
# )
```

Set `DELFT3D_IMAGE` to use a different image tag and `CONTAINER_ENGINE` to
force `podman` or `docker`.

### Exporting from the Delft3D FM GUI (Windows)

The Linux image has no GUI. In the Windows GUI, use **Export → DIMR
configuration** for coupled models (D-Flow FM + D-Waves) or **Export → Flow
Flexible Mesh model** for standalone D-Flow FM, then copy that folder to the
Linux machine. The included `examples/` of the Delft3D source tree (and the
GUI tutorials) show the expected folder layout.

---

## Build from source

The image is fully reproducible from the public Deltares source code.

**Requirements:** x86_64 Linux, Podman (or Docker), `git`, `bash`, ~40 GB free
disk, 8 GB+ RAM, 4+ CPU cores. A full build took about 2 hours on a 4-core
laptop.

```bash
git clone https://github.com/shriar/delft3dfm-container.git
cd delft3dfm-container
./build.sh
```

`build.sh`:

1. clones `https://github.com/Deltares/Delft3D.git` at tag
   `DIMRset_2026.02` (commit `5a4649830b1e5072caf019fb4850bbdefd9ad431`);
2. applies [`patches/0001-build-sh-fm-suite-and-jobs.patch`](patches/0001-build-sh-fm-suite-and-jobs.patch)
   to `build.sh` — at this release the script documents `fm-suite` but lacks
   its argument case, and it builds with unlimited parallelism. The patch adds
   the missing cases and caps parallel compile jobs via `DELFT3D_BUILD_JOBS`
   (default `4`);
3. builds the three Deltares container stages:
   - `buildtools` — AlmaLinux 8 + Intel oneAPI 2024.2 (`ifx`), Intel MPI, MKL
   - `third-party-libs` — PETSc, ESMF, NetCDF-C/Fortran, HDF5, PROJ, GDAL,
     METIS, Boost, Expat, Xerces, SQLite, TIFF, … from source
   - `fm-suite` runtime via `doc/delft3d.Dockerfile` (`CONFIGURATION=fm-suite`,
     `BUILD_TYPE=Release`)
4. adds this repository's `NOTICE.md`, `README.md`, `LICENSE` and `licenses/`
   into `/delft3d/share/licenses/` and tags the final image
   `localhost/delft3dfm:2026.02`;
5. smoke-tests the bundled `01_dflowfm_sequential` and
   `08_dflowfm_sequential_dwaves` examples.

Optional environment variables: `WORK` (build directory, default `.work/`),
`CONTAINER_ENGINE`, `FINAL_IMAGE`, `EXPORT=1` (also write
`dist/delft3dfm-container-2026.02.tar` + `.zst` + `.sha256`).

The intermediate `buildtools` and `third-party-libs` images contain the Intel
compiler toolchain and are **not** meant for redistribution; only the final
runtime image is published.

---

## Verification

The published image was checked with:

| Test | Result |
|---|---|
| Bundled `examples/dflowfm/01_dflowfm_sequential` (DIMR + D-Flow FM) | passes, 4 OpenMP threads |
| Bundled `examples/dflowfm/08_dflowfm_sequential_dwaves` (DIMR + D-Flow FM + SWAN/ESMF) | passes, outputs `wavh-*.nc` |
| Standalone `run_dflowfm.sh f34.mdu -t 4` | passes |
| Coupled 12 h D-Flow FM + D-Waves test on a 4-core laptop | 11 m 45 s wall (≈61× real time): Waves 643 s, FlowFM 62 s |

---

## Licences and notices

Delft3D FM is open source under **AGPL-3.0 / GPL-3.0 / LGPL-2.1** (and
third-party licences). In particular, D-Flow FM is AGPL-3.0; DIMR, D-Waves,
SWAN and D-WAQ are GPL-3.0; FBC is GPL-2.0; utilities such as Nefis are
LGPL-2.1 / BSD. The image also bundles Intel oneAPI **runtime** libraries and
other third-party libraries.

- [`NOTICE.md`](NOTICE.md) — attribution, component licences, Intel notice,
  source-availability statement, disclaimer.
- [`licenses/`](licenses/) — Delft3D licence texts and third-party licence
  files; the same files are installed in the image under
  `/delft3d/share/licenses/`.
- **Corresponding source:** upstream tag `DIMRset_2026.02` (commit
  `5a46498`) plus this repository's build scripts and
  `patches/0001-build-sh-fm-suite-and-jobs.patch` (no engine source code is
  modified). Building from source is documented above.

This repository's own files are licensed under **AGPL-3.0**
(see [`LICENSE`](LICENSE)). This is a community build and is **not** an
official Deltares product; "Delft3D" and "Intel" are trademarks of their
respective owners.

---

## Repository layout

```
README.md
LICENSE                         AGPL-3.0 for this repository's files
NOTICE.md                       attribution, component licences, Intel notice
RELEASE_NOTES.md                notes for the current release
build.sh                        reproducible builder (source -> image -> smoke test)
patches/                        local patch to upstream build.sh at DIMRset_2026.02
container/Dockerfile.release    adds notices/licences to the runtime image
container/run_model.sh          tiny wrapper: run a model folder in the container
tools/d3d_kernel.py             Python helper to launch kernels via the container
licenses/                       Delft3D and third-party licence texts
```

## Related

- Deltares Delft3D source: <https://github.com/Deltares/Delft3D>
- Deltares Delft3D manuals: <https://oss.deltares.nl/web/delft3dfm>
- Python pre/post-processing: [`dfm_tools`](https://github.com/Deltares/dfm_tools),
  [`HYDROLIB-core`](https://github.com/Deltares/HYDROLIB-core)
