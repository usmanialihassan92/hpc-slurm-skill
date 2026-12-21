# Projects and environments

## New project checklist

1. `hpc check` (the user is logged in).
2. Link the local repo to a folder on the cluster: `hpc save --project HPC_CLUSTER=<c> HPC_PROJECT=<folder>`.
3. Send the code: `hpc sync` (git bundle, see `reference/data.md`). Commit first: only committed code goes.
4. Job scripts: render the templates into the repo, commit, sync again:
   ```bash
   hpc render setup-env slurm/setup-env.sbatch
   hpc render job-1gpu   slurm/job-1gpu.sbatch      # then replace the TODO command line
   ```
5. Build the venv: show the user the setup job (1 h limit) and submit it after they agree:
   `hpc run 'cd $HPC_PROJ_DIR && mkdir -p logs && sbatch slurm/setup-env.sbatch'`. When it is done, read the
   log: the `torch ... cuda: True <GPU name>` line must be there.
6. Smoke job: few iterations, 1 GPU, 15–30 min limit, before any real run.
7. Measure the run time, set limits to ~1.5x, submit the shortest jobs first (`reference/jobs.md`).
8. Write a stdlib-only export script and pull results after each batch (`reference/data.md`).

Project specifics (job names, configs, export scripts) belong in the project's own files (README,
CLAUDE.md / AGENTS.md), not in this skill.

## Directory rule

Write only inside `HPC_WORK_ROOT` on the cluster: code, venvs, data, runs, logs, **and all caches**.
- `$HOME` is small on most clusters. `pip install --user`, `~/.cache` (pip, Hugging Face, torch, triton) and
  often `/tmp` default there: redirect them (the environment block of the templates does).
- Read-only commands anywhere are fine (`squeue`, `sacct`, `sinfo`, `module avail/spider`, reading shared
  datasets).
- Node-local scratch inside a job: ask the user first, and clean it up at the end of the job.

## Modules

```bash
module purge
module load <full versions from HPC_MODULES_GPU>
module spider <name>            # all versions; `module spider <name>/<ver>` = what to load first
```
Always load full versions (defaults change). Clusters with separate GPU and CPU software trees may show
different modules on the login node than on GPU nodes: check the profile.

## Venv

- Build the venv **where it will run**: in a short GPU job (`templates/setup-env.sbatch`). This is required
  when the login node has another CPU architecture than the GPU nodes (the profile and `hpc discover` say),
  and keeps heavy pip work off the login node elsewhere.
- One venv per cluster (and per architecture): venvs cannot be copied between clusters.
- Install torch from the wheel index in `HPC_TORCH_INDEX` (CUDA and architecture must match), then the
  project (`pip install -e .` or `-r requirements.txt`). The template saves `pip freeze` to `logs/`.
- Activate in every job after loading the same modules (`templates/env-block.sh`).
- A module-provided PyTorch is an alternative to wheels when the site offers one.

## Environment block (in every job)

`templates/env-block.sh`, included by the job templates: loads the modules, activates `.venv`, points
`HF_HOME`, `XDG_CACHE_HOME`, `PIP_CACHE_DIR`, `TRITON_CACHE_DIR`, `TORCH_HOME` and `TMPDIR` into
`HPC_WORK_ROOT/.cache`, sets `PYTHONUNBUFFERED=1` and a small `OMP_NUM_THREADS`, then runs
`HPC_JOB_ENV_EXTRA` (site fixes).
