# Contributing

Thanks for helping! The most valuable contributions are **cluster profiles** and **reports of what worked**
(or didn't) on your cluster.

## Add a cluster profile

1. Connect the cluster with the skill's setup (it works without a profile) and run `hpc discover`.
2. Copy [`skills/hpc/clusters/_template.md`](skills/hpc/clusters/_template.md) to
   `skills/hpc/clusters/<name>.md` and fill it in from the scan, the site's documentation and your experience.
   Especially useful:
   - account naming
   - default and maximum time limits
   - a module set that is known to work
   - the CPU architecture of the GPU nodes
   - how usage is charged
   - the pending reasons that mean "limit reached"
   - site quirks
3. Add a row to the "Supported clusters" table in the README.
4. Open a pull request. If you cannot test everything, open an issue with the
   "Support a new cluster" template instead.

## Rules for everything in this repository

- **No personal data:** no usernames, project or account ids, personal folder names, job ids or
  hostnames of your own machines. Use `<placeholders>`. Before committing, check for leftovers, e.g.
  `git grep -niE "<your username>|<your project id>"`.
- **Say what is tested:** mark anything you have not run yourself as *(untested)*, and write down the date
  or software versions for facts that change (modules, known-good package versions).
- **Facts for everyone go in the profile; procedures go in `reference/`; user choices go in the settings
  file**, never into the skill.
- **Safety rules stay:**
  - write only inside the work folder
  - ask before spending allocation
  - never handle passwords or 2FA
  - no retry loops on failed logins
- Keep the skill readable for both Claude Code and Codex: plain Markdown, no tool names of one product,
  shell commands through `scripts/hpc`.

## Changing `scripts/hpc` or `scripts/discover.sh`

- Bash 4+, POSIX tools only. It must work in Git Bash on Windows and in bash on macOS/Linux.
- `discover.sh` must stay **read-only**, and every slow command needs a time limit (`t 30 ...`).
- Settings files are parsed, never `source`d.
- Run the offline self-test, which uses a stand-in cluster and needs no network:
  ```bash
  bash tests/selftest.sh
  ```
- If you can, also test on a real cluster: `hpc check`, `hpc discover`, `hpc sync` into a scratch folder in
  your work root, and `hpc render <template> | hpc run 'cd $HPC_WORK_ROOT && sbatch --test-only'`
  (`--test-only` creates no job and costs nothing).

## Line endings

Everything is committed with LF endings (`.gitattributes`); shell scripts with CRLF fail on Linux.
