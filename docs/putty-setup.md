# PuTTY setup (Windows)

The skill never types your password. You log in once in PuTTY, keep that window open, and the agent's
commands (`plink`, `pscp`) run through that same connection. This needs one setting, plus a saved session.

**Install:** [PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/latest.html) (the MSI installs
`putty.exe`, `plink.exe` and `pscp.exe` into `C:\Program Files\PuTTY\`), and
[Git for Windows](https://git-scm.com/download/win) for Git Bash.

## One-time setup (per cluster)

### 1. Session: host and port

Start PuTTY. On the **Session** page enter the login host, e.g. `kebnekaise.hpc2n.umu.se` or
`login.hpc.arrhenius.naiss.se`, port `22`, connection type **SSH**. You may write `username@host` to
include your username here, as in the screenshot.

![Session page: host name, port 22, SSH; saved session name and Save](images/putty-1-session.png)

Don't save yet: first make the settings in steps 2–4, then come back to this page (step 5).

### 2. Connection → Data: username

Under **Connection → Data**, put your cluster username in **Auto-login username**, unless you already
used `username@host` in step 1 (as in the screenshot, where the field stays empty).

![Connection → Data: auto-login username](images/putty-2-data.png)

### 3. Connection → SSH: share the connection

Under **Connection → SSH**, tick **Share SSH connections if possible**. Leave both permitted roles,
**Upstream** and **Downstream**, ticked (the default).

![Connection → SSH: Share SSH connections if possible](images/putty-3-share-ssh.png)

Without this setting every `plink` call opens a new connection, asks for the password, and fails with
`Cannot answer interactive prompts in batch mode`.

### 4. Connection: keepalives (recommended)

Under **Connection**, set **Seconds between keepalives** to `60`. Idle connections are then less likely
to be dropped by firewalls *(untested: the session can still drop overnight or when the network changes)*.

### 5. Save the session

Back on **Session**, type a short name under **Saved Sessions** (e.g. `arrhenius`, `hpc2n`) and click
**Save**. Setup asks for this name. To change a setting later: select the session, **Load**, change it,
then **Save** again.

## Every working session

1. Start PuTTY, double-click the saved session, log in (password, and 2FA if your site uses it).
2. **Keep this window open** (you may minimize it). The agent's commands use it.
3. Test it in Git Bash:
   ```bash
   "/c/Program Files/PuTTY/plink.exe" -share -batch arrhenius hostname
   ```
   This should print the login node's name without asking anything. Through the skill: `hpc check`.

### Keep the window busy: a live view of the agent's jobs (optional)

Instead of leaving the PuTTY window at an idle prompt, let it show your jobs, refreshed every minute:

```bash
watch -n 60 'squeue --me -o "%.10i %.30j %.9T %.10M %.10l %.20R"'
```

![PuTTY window running watch squeue: running and pending jobs, refreshed every 60 s](images/putty-4-watch-squeue.png)

- **Shows what the agent is doing:** the jobs it submits appear here by name, with state, run time, time
  limit and reason for waiting (like the agent's `hpc queue`, with names cut to 30 characters to fit
  an 80-column window).
- **Steady traffic:** output every minute keeps the connection from looking idle to firewalls and to sites
  that log out idle shells (`TMOUT`).
- **Doesn't disturb the agent:** its commands run in their own channels of the shared connection, so the
  window can be busy.
- **Ctrl+C** gives you the prompt back.

To also see the end of the newest log of a project:
```bash
cd <your work folder>/<project>
watch -n 60 'squeue --me -o "%.10i %.30j %.9T %.10M %.10l %.20R"; echo; tail -n 5 "$(ls -t logs/*.out | head -1)"'
```

Notes:
- Use **60 seconds or more**: every `squeue` call queries the cluster's central scheduler, and sites ask
  users not to poll it every few seconds.
- On older Slurm, use `squeue -u $USER` instead of `--me`.
- This helps but is **not a guarantee**. Laptop sleep, network changes and a site's maximum session
  length still end the connection.

### When the connection drops

When the window closes, the network changes, or the site logs you out (often overnight), commands fail
with `FATAL ERROR: Cannot answer interactive prompts in batch mode`. Log in again; the agent will ask you
to. **Jobs keep running on the cluster** while you are disconnected; only monitoring and copying pause.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `Cannot answer interactive prompts in batch mode` | the PuTTY window is closed or logged out, or step 3 is missing: log in again / tick the setting, **Save**, reconnect |
| plink connects but asks for a password in the PuTTY window | the window was opened **before** ticking the setting: close it and open the saved session again |
| `plink: command not found` in Git Bash | use the full path `"/c/Program Files/PuTTY/plink.exe"`, or set `HPC_PLINK` / `HPC_PSCP` |
| Remote commands break on quotes or `$` | you ran them from PowerShell or cmd: use Git Bash |
| Host key prompt on first use | log in once interactively in PuTTY and accept the key; `plink -batch` cannot accept it |

SSH keys (PuTTYgen, Pageant) are an alternative where the site accepts them. Kebnekaise, for example,
does not, and sites with 2FA still need an interactive login, so connection sharing is the general
solution.
