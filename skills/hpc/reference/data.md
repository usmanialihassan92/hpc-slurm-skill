# Moving code, data and results

## Code: local git repo → cluster (`hpc sync`)

```bash
hpc sync            # branch from .hpc.env (HPC_BRANCH, default main), or: hpc sync <branch>
```
What it does: the first time, it sends a git bundle of the branch and clones it into `HPC_PROJ_DIR`. Later,
it asks the cluster for its commit and sends only the newer commits, then `git pull --ff-only` from the
bundle. No GitHub access or credentials are needed on the cluster. Bundles are kept in
`HPC_WORK_ROOT/.hpc-bundles/`.

- Only **committed** code is sent; commit first.
- Do not edit files on the cluster: a modified tree blocks the pull (`sync` stops and says so).
  `git checkout -- <file>` on the cluster restores a file.
- Commit with LF line endings so shell scripts run on Linux: `.gitattributes` with `* text=auto eol=lf`
  (at least `*.sh text eol=lf` and `*.sbatch text eol=lf`).
- If the cluster has a commit the local repo does not, `sync` stops; sort it out by hand.

## Single files and folders

```bash
hpc put local.txt runs/x/local.txt         # relative remote paths are inside HPC_PROJ_DIR
hpc get runs/x/summary.json results/        # one file: written to .part first, then moved
hpc get -r runs/x results/                  # a folder
```

## Results back to the laptop (tested pattern)

Produce **one** export file on the cluster, then fetch it:
```bash
hpc run 'cd $HPC_PROJ_DIR && python3 - --out runs/export.json' < scripts/export_results.py
hpc get runs/export.json results/export.json
```
- Keep export scripts **stdlib-only** if the login node cannot run the project venv (another CPU
  architecture, or no modules loaded); they then run with the system `python3`.
- Build spreadsheets and plots locally from the export.
- Small text outputs can be read directly: `hpc run 'cat ...'`, `tail`.

## Many files (tar over the connection) *(untested)*

```bash
hpc run 'cd $HPC_PROJ_DIR && tar czf - runs/deploy' > "$TEMP/deploy.tgz" && tar xzf "$TEMP/deploy.tgz" -C <repo>
```
For large files (checkpoints, datasets) use `hpc get`, or leave them on the cluster and note their paths.

## Datasets

- Central datasets: the profile, or `module spider <name>` / the site's dataset folder.
- Own datasets: into `HPC_WORK_ROOT/datasets/` (`hpc put -r`, or download inside a job when compute nodes
  have internet), so other projects can reuse them.
