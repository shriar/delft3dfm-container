# Notices and third-party licences

This repository and its container image are a **community build**. They are not
affiliated with, sponsored by, or endorsed by Stichting Deltares or Intel.

## Delft3D

The image contains compiled binaries built from the open-source Delft3D source
code:

- **Source:** <https://github.com/Deltares/Delft3D>
- **Release tag:** `DIMRset_2026.02` — commit
  `5a4649830b1e5072caf019fb4850bbdefd9ad431`
- **Copyright:** Stichting Deltares and contributors
- **Upstream licence information:** see
  [`licenses/Delft3D-LICENSE.txt`](licenses/Delft3D-LICENSE.txt) and the
  licence texts in [`licenses/`](licenses/)

The Delft3D package is under multiple licences. The main components installed
in this image are, based on the source headers at the tag above:

| Component | Licence |
|---|---|
| D-Flow FM (`dflowfm`) | GNU AGPL-3.0 |
| DIMR (`dimr`) | GNU GPL-3.0 |
| D-Waves (`wave`) | GNU GPL-3.0 |
| SWAN | GNU GPL-3.0 (or later) |
| D-WAQ / WAQ tools | GNU GPL-3.0 |
| FBC | GNU GPL-2.0 |
| Utilities such as Nefis | LGPL-2.1 / BSD |
| Third-party libraries (PETSc, HDF5, METIS, PROJ, Boost, Eigen, Expat, NetCDF, ESMF, GDAL, …) | their respective licences |

Selected third-party licence texts are included in
[`licenses/third_party/`](licenses/third_party/). All upstream licence files
are available in the Delft3D source tree at the pinned tag.

### Local modifications

No engine source code is modified. The only source-tree change is
[`patches/0001-build-sh-fm-suite-and-jobs.patch`](patches/0001-build-sh-fm-suite-and-jobs.patch),
which changes `build.sh` to:

1. accept the documented `fm-suite` / `d3d4-suite` configuration arguments
   (the argument cases are missing at this release), and
2. make parallel compile jobs configurable via `DELFT3D_BUILD_JOBS` (default
   `4`, instead of unbounded parallelism).

### Complete corresponding source

The complete corresponding source for the binaries in the image is:

1. the upstream source at tag `DIMRset_2026.02` (commit
   `5a4649830b1e5072caf019fb4850bbdefd9ad431`), and
2. this repository's patch and build scripts (`build.sh`, `patches/`,
   `container/Dockerfile.release`).

See "Build from source" in the [README](README.md) for the exact commands.
Licence texts are installed in the image under `/delft3d/share/licenses/`
(`agpl-3.0.txt`, `gpl-3.0.txt`, `lgpl-2.1.txt`, `bsd-2.txt`, `bsd-3.txt`,
this notice, and the repository's `licenses/` directory).

## Intel oneAPI runtime libraries

The runtime image bundles runtime libraries copied from the Intel oneAPI 2024.2
build environment so that the Delft3D binaries run without a local Intel
installation. These include, among others:

`libifcoremt.so.5`, `libifport.so.5`, `libimf.so`, `libintlc.so.5`,
`libiomp5.so`, `libirc.so`, `libmkl_core.so.2`, `libmkl_intel_lp64.so.2`,
`libmkl_sequential.so.2`, `libmpi.so.12`, `libmpicxx.so.12`,
`libmpifort.so.12`, `libsvml.so`

They are redistributed only as runtime components of this combined work, not
as a standalone SDK. Intel compilers and build tools are **not** included in
the published image. Use of these libraries is subject to Intel's oneAPI
licence terms (Intel oneAPI End User License Agreement / Simplified Software
License and the oneAPI redistributables list):

- <https://www.intel.com/content/www/us/en/developer/articles/license/end-user-license-agreement.html>
- <https://www.intel.com/content/www/us/en/developer/articles/license/redistributable-files.html>

See also [`licenses/Intel-oneAPI-runtime-notice.md`](licenses/Intel-oneAPI-runtime-notice.md).

## Trademarks and disclaimer

"Delft3D", "Delft3D Flexible Mesh" and "Deltares" are names/trademarks of
Stichting Deltares. "Intel" and "oneAPI" are trademarks of Intel Corporation.
Other names may be trademarks of their respective owners. This project is an
independent community build; it is not an official Deltares or Intel product
and is provided **without warranty of any kind**, express or implied. Use at
your own risk.
