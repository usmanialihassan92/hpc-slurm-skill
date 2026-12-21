# Common problems

Cluster-specific problems are in the profile (`clusters/<name>.md`, section "Common problems").

| Symptom | Cause / fix |
|---|---|
| `Cannot answer interactive prompts in batch mode` (PuTTY) | session window closed, logged out, or "Share SSH connections" not ticked: user logs in again. Do not retry in a loop. |
| `Permission denied` / `BatchMode` failure (OpenSSH) | no live ControlMaster connection: user runs `ssh <alias>` and logs in |
| Remote command breaks on quotes, `$` or `\|` | run from PowerShell/cmd: use Git Bash (`bash <skill>/scripts/hpc ...`) |
| `$VAR` empty in a remote command | double quotes locally expanded it: use single quotes, or `\$VAR` in an unquoted heredoc |
| `hpc: several clusters configured` | pass `-c NAME`, put `HPC_CLUSTER` in `.hpc.env`, or `hpc save --default NAME` |
| Job ends after a few minutes | default time limit: always pass `-t` |
| `Invalid account or account/partition combination` | wrong `-A` form for this site: see the profile |
| `Requested node configuration is not available` | GPU type not in the allocation, or too many cores/memory |
| Jobs pending with an `AssocGrp...` reason | project limit: time limits too long or budget used up (profile) |
| `$HOME` quota full | caches not redirected: use the environment block; `pip cache purge` |
| venv python fails on the login node | different CPU architecture than the GPU nodes: run in a job, keep login-node scripts stdlib-only |
| `module: command not found` in a job | the job's shell did not load the module system: start scripts with `#!/usr/bin/env bash` and check the site's docs (some need `#!/bin/bash -l`) |
| OOM kill with many data-loader workers | fewer workers, `prefetch_factor=2`, compact per-worker dataset index |
| Benchmark numbers differ between jobs | shared nodes: compare within one job; `--exclusive` for paper numbers |
| `hpc sync`: cluster copy has modified files | someone edited on the cluster: inspect with `git status` there, restore with `git checkout -- <file>` |
| Shell script fails with `$'\r': command not found` | CRLF line endings: `.gitattributes` `* text=auto eol=lf`, recommit |
