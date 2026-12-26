"""Run Delft3D FM 2026.02 kernels through the published container image.

This helper is for Python code that already drives Delft3D FM from the
command line (for example a model runner that stages inputs into a run
directory).  It needs Podman or Docker on a Linux host.

Example
-------
::

    import os
    import subprocess
    from pathlib import Path
    from tools.d3d_kernel import kernel_env, kernel_cmd

    run_dir = Path("my_model").resolve()
    threads = 4
    env = kernel_env(os.environ, threads)

    # coupled D-Flow FM + D-Waves run (dimr_config.xml in run_dir)
    subprocess.run(
        kernel_cmd("dimr", "dimr_config.xml", run_dir, threads),
        cwd=run_dir, env=env, check=True,
    )

    # standalone D-Flow FM run (FlowFM.mdu in run_dir)
    subprocess.run(
        kernel_cmd("dflowfm", "FlowFM.mdu", run_dir, threads,
                   extra=("-t", str(threads))),
        cwd=run_dir, env=env, check=True,
    )

The run directory is bind-mounted at ``/work`` inside the container, so all
paths in the model input files should be relative to that directory (the
usual Delft3D FM export layout).

Environment variables:
    ``DELFT3D_IMAGE``     image tag (default: ghcr.io/shriar/delft3dfm-container:2026.02)
    ``CONTAINER_ENGINE``  path/name of podman or docker
    ``DELFT3D_SHM``       shared-memory size for coupled runs (default: 4g)
"""

from __future__ import annotations

import os
import shutil
from pathlib import Path

DEFAULT_IMAGE = "ghcr.io/shriar/delft3dfm-container:2026.02"
IMAGE = os.environ.get("DELFT3D_IMAGE", DEFAULT_IMAGE)
LINUX_SHM = os.environ.get("DELFT3D_SHM", "4g")


def _engine() -> str:
    """Return the container engine to use (podman preferred, then docker)."""
    forced = os.environ.get("CONTAINER_ENGINE")
    if forced:
        return shutil.which(forced) or forced
    for candidate in ("podman", "docker"):
        found = shutil.which(candidate)
        if found:
            return found
    raise RuntimeError(
        "Neither podman nor docker was found in PATH; a container engine is "
        "required to run the Delft3D FM container image."
    )


def kernel_env(base_env, threads: int) -> dict:
    """Return a copy of *base_env* with OMP_NUM_THREADS set."""
    env = dict(base_env)
    env["OMP_NUM_THREADS"] = str(threads)
    return env


def kernel_cmd(
    kind: str,
    model_file: str,
    run_dir: Path,
    threads: int,
    extra: tuple[str, ...] = (),
) -> list[str]:
    """Build the command list that runs a kernel in *run_dir*.

    Parameters
    ----------
    kind
        ``"dimr"`` for coupled runs (D-Flow FM + D-Waves, config file such as
        ``dimr_config.xml``) or ``"dflowfm"`` for standalone D-Flow FM
        (input ``FlowFM.mdu``).
    model_file
        File name relative to *run_dir*.
    run_dir
        Model working directory; mounted at ``/work`` in the container.
    threads
        Number of OpenMP threads (also passed as ``-t`` for ``dflowfm``).
    extra
        Additional kernel arguments appended to the ``run_dflowfm.sh`` call.
    """
    if kind not in ("dimr", "dflowfm"):
        raise ValueError(f"unknown kernel kind: {kind!r}")

    if kind == "dimr":
        inner = ["/delft3d/bin/run_dimr.sh", "-m", model_file, *extra]
    else:
        inner = ["/delft3d/bin/run_dflowfm.sh", model_file, "-t", str(threads), *extra]

    return [
        _engine(),
        "run",
        "--rm",
        "--network=none",
        f"--shm-size={LINUX_SHM}",
        "-v",
        f"{Path(run_dir).resolve()}:/work",
        "-w",
        "/work",
        "-e",
        f"OMP_NUM_THREADS={threads}",
        IMAGE,
        *inner,
    ]
