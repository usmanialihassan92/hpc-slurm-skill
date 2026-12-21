---
name: hpc
description: Work on a Slurm HPC cluster from the user's computer over a shared, already logged-in SSH connection (PuTTY plink/pscp on Windows, OpenSSH ControlMaster on macOS/Linux) - first-time setup that asks for the username and work folder and finds accounts, partitions, GPUs and modules itself; venv and module setup; job scripts from templates; submitting, monitoring and waiting for jobs; syncing code with git bundles; pulling results back. Profiles for Arrhenius (NAISS) and Kebnekaise (HPC2N) included. Use whenever a task touches an HPC cluster, Slurm (sbatch, squeue, sacct), plink/pscp, ssh to a cluster, or moving code, data or results to or from one.
---

# hpc: work on a Slurm cluster

`<skill>` = the folder containing this file. All cluster access goes through the wrapper script; below,
`hpc` means `bash "<skill>/scripts/hpc"` (always call it through `bash`, with the absolute path). Run it from
a POSIX shell: Git Bash on Windows (not PowerShell or cmd), any shell on macOS/Linux.

## Start of every task

1. `hpc config`. If it reports no settings, do **setup** first (`reference/setup.md`), then continue the
   task. If several clusters are configured and nothing selects one, ask which, then use `hpc -c NAME ...`.
2. Read the cluster's profile (`clusters/<HPC_PROFILE>.md`, path shown by `hpc config`) before writing job
   scripts, choosing GPUs or estimating cost.
3. `hpc check`. If it fails, ask the user to log in (PuTTY session window / `ssh <alias>`) and keep it open;
   try once more after they confirm. Never loop on a failed login. Once per session, you may suggest the
   live job view for that window (`reference/connection.md`, "Keeping it alive").
4. Give jobs clear names (`-J <project>-<what>`), so the user can follow them in that view.

## Rules

- **Directory rule:** never write on the cluster outside `HPC_WORK_ROOT` (code, venvs, data, runs, logs,
  caches). Read-only commands anywhere are fine.
- **Before spending allocation** (`sbatch`, `scancel`, `scontrol update`): show the jobs, GPU types, time
  limits, order (shortest first) and cost, and get a go-ahead unless the user already gave one for exactly
  this (`reference/jobs.md`).
- **No secrets:** never ask for, store or type passwords, 2FA codes or private keys. The user logs in; the
  skill reuses that connection.
- **Settings** live in `~/.config/hpc-skill/` and the project's `.hpc.env`; change them only with
  `hpc save` (after the user agrees) or by the user's hand. Project specifics (job names, configs) come from
  the project's own files (README, CLAUDE.md, AGENTS.md).
- Items marked *(untested)* have not been used in practice: say so if you rely on one, and tell the user
  when one works, so the skill can be updated.

## Tasks

| The user wants | Do |
|---|---|
| set up / connect a cluster, "setup", "--refresh" | `reference/setup.md` |
| status, "what's running" | `hpc queue`; details with `sacct` (`reference/jobs.md`) |
| a new project on the cluster | `reference/projects.md` (checklist) |
| a venv, modules, packages | `reference/projects.md`, plus the profile's "Environment" |
| job scripts, submit, cancel, time limits, budget | `reference/jobs.md` + profile "Queue and budget" |
| wait until jobs finish | `hpc watch NAME` as a background command (`reference/jobs.md`) |
| send code | `hpc sync` (`reference/data.md`) |
| copy files, pull results | `hpc put` / `hpc get`, export pattern (`reference/data.md`) |
| connection trouble, PuTTY/OpenSSH setup | `reference/connection.md` |
| an error message | `reference/troubleshooting.md`, then the profile's "Common problems" |
| support a new cluster | setup without a profile, then write `clusters/<name>.md` from `clusters/_template.md` |

## The wrapper

```
hpc [-c CLUSTER] COMMAND
  clusters | config | save CLUSTER K=V.. | save --project K=V.. | save --default CLUSTER
  check | run 'CMD' | run < script.sh | put [-r] LOCAL REMOTE | get [-r] REMOTE LOCAL
  discover | queue | watch NAME|IDS [SECS] | sync [BRANCH] | render TEMPLATE [OUT]
```
- Remote commands get `HPC_WORK_ROOT` and `HPC_PROJ_DIR` exported: `hpc run 'cd $HPC_PROJ_DIR && ls'`
  (single quotes, so `$` expands on the cluster).
- Relative remote paths in `put`/`get` are inside `HPC_PROJ_DIR`.
- Templates (`templates/`): `setup-env`, `job-1gpu`, `job-multigpu`, `job-cpu`; `render` fills in the
  settings and drops `#SBATCH` lines whose setting is empty.
