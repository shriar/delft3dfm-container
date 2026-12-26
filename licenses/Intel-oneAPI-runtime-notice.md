# Intel oneAPI runtime libraries in this image

The published runtime image includes runtime libraries from the Intel oneAPI
2024.2 toolchain (Intel Fortran `ifx` runtime, Intel MPI 2021.13, Intel MKL,
OpenMP runtime, math/vector libraries) so the Delft3D FM binaries can run
without a local Intel installation. Examples: `libifcoremt`, `libifport`,
`libimf`, `libintlc`, `libiomp5`, `libirc`, `libmkl_core`,
`libmkl_intel_lp64`, `libmkl_sequential`, `libmpi`, `libmpicxx`, `libmpifort`,
`libsvml`.

The Intel compilers and SDK are **not** part of the published image; they are
only present in the local build-stage images (`buildtools`, `third-party-libs`)
which are not redistributed.

These libraries are included as part of the combined Delft3D FM application.
Their use and redistribution are governed by Intel's oneAPI licence terms:

- Intel oneAPI End User License Agreement:
  <https://www.intel.com/content/www/us/en/developer/articles/license/end-user-license-agreement.html>
- Intel oneAPI redistributable files:
  <https://www.intel.com/content/www/us/en/developer/articles/license/redistributable-files.html>

This project is not affiliated with or endorsed by Intel.
