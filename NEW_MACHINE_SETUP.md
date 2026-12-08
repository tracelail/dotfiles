# New machine setup: runbook for Claude Code

Claude Code works through this file on a fresh Debian machine, with Trace at the keyboard.
Goal: a working machine from `tracelail/dotfiles` (chezmoi), and a log entry in
`docs/setup-log.md` that makes the next machine smoother than this one.

Trace starts it with: *"Work through NEW_MACHINE_SETUP.md."*

---

## Step 0: Trace, before starting Claude Code

Run these in a terminal on the new machine. They install Claude Code from Anthropic's apt
repo, using the same key and list paths the dotfiles use, so the later apply changes nothing here.

```bash
sudo apt update && sudo apt install -y curl git gnupg ca-certificates
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL -o /etc/apt/keyrings/claude-code.asc https://downloads.claude.ai/keys/claude-code.asc
gpg --show-keys /etc/apt/keyrings/claude-code.asc   # must show 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/stable stable main" | sudo tee /etc/apt/sources.list.d/claude-code.list
sudo apt update && sudo apt install -y claude-code
mkdir -p ~/setup && cd ~/setup
curl -fsSLO https://raw.githubusercontent.com/tracelail/dotfiles/main/NEW_MACHINE_SETUP.md
claude
```

If the migration branch is not merged yet, download from `chezmoi-migration` instead of `main`.

---

## Rules for Claude (read first, they override everything below)

1. **Trace runs anything that needs a password or answers a prompt.** You cannot type passwords
   and must not try (no `sudo -S`, no askpass tricks, no editing sudoers). Give Trace the exact
   command in a `bash` block; read its log afterwards.
2. **Never print secrets.** Trace's chezmoi answers (OpenWeatherMap key, city ID, lat/lon, git
   email) live in `~/.config/chezmoi/chezmoi.toml`. Never `cat` it, never run `chezmoi data`
   unfiltered, never read the weather script or `redshift.conf` in full. To check a value exists,
   print only whether it is empty: `chezmoi data | jq '.owm_api_key | length > 0'`.
3. **Never weaken verification to get past an error.** No `trusted=yes`, `--allow-insecure`,
   `--allow-unauthenticated`, `curl -k`, skipped fingerprint checks, or `|| true` on an install.
   Fix the cause.
4. **No commits, no pushes, no deletes.** Edit files in the chezmoi source dir and show the diff;
   Trace commits and pushes. Never delete or overwrite anything in `$HOME` outside what chezmoi
   manages; never run `chezmoi purge` or `chezmoi init --force`.
5. **Don't trust "success".** Every step ends with the check listed for it. If a check fails,
   it's an issue: log it.
6. **Log every issue**, even ones fixed in a minute (format in Step 6). The log is the point.
7. **Stop and ask** before anything not described here: a new package, a different install
   method, a change to machine_type behavior.

---

## Step 1: preflight (Claude, read-only)

1. If `~/.local/share/chezmoi/docs/setup-log.md` exists (re-run), read it. Otherwise read it from
   GitHub (`curl -fsSL https://raw.githubusercontent.com/tracelail/dotfiles/<branch>/docs/setup-log.md`).
   Note every open issue and every "watch for" item; check for them proactively below.
2. Record into a scratch note (becomes the log header in Step 6):
   - `hostname`, `date -I`, `/etc/os-release` (ID, VERSION_ID, VERSION_CODENAME), `uname -m`
   - desktop session (`echo $XDG_CURRENT_DESKTOP`), RAM (`free -h`), free disk on `/` and `$HOME`
   - network up (`curl -fsSI https://github.com >/dev/null && echo ok`)
3. Stop and tell Trace if: not Debian, VERSION_ID not 12 or 13 (packages.yaml only has
   release-specific lists for those), not x86_64 (all .deb URLs are amd64), or under ~15 GB free.
4. Ask Trace which machine type this is, and recommend:
   - `desktop`: Cinnamon laptop for school and daily use, no pipelines.
   - `both`: laptop that also runs Nextflow and Docker. **Default recommendation for Trace's laptops.**
   - `dev`: headless server.
5. Decide the branch: `git ls-remote https://github.com/tracelail/dotfiles chezmoi-migration`. If that
   branch still exists and is ahead of main, use `--branch chezmoi-migration`; otherwise main.

---

## Step 2: init (Trace, interactive, not logged)

Prompts are answered here, so this run is **not** recorded (a recording would capture the
answers). Give Trace this command, with the branch flag only if Step 1.5 says so:

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init --branch chezmoi-migration tracelail/dotfiles
```

Tell Trace what the prompts will ask, before they run it:
- Machine type (from Step 1.4), Git commit email.
- Desktop and both only: OpenWeatherMap API key and city ID (see README "OpenWeatherMap"; a new
  key can take hours to activate, which is fine), Redshift latitude and longitude (two decimals is
  plenty), network interface for Conky (accept the detected default).

Check (Claude): `~/.local/bin/chezmoi doctor` has no `failed` rows;
`~/.local/bin/chezmoi data | jq -r '.machine_type'` matches; source dir is on the expected branch
(`git -C ~/.local/share/chezmoi branch --show-current`).

---

## Step 3: apply (Trace runs it, recorded for Claude)

Expect 10 to 25 minutes (apt, desktop apps, R packages; Bioconductor packages compile). It asks
for Trace's sudo password once near the start.

```bash
mkdir -p ~/setup/logs && script -q -e -c "$HOME/.local/bin/chezmoi apply -v" ~/setup/logs/apply-$(date +%Y%m%d-%H%M%S).log
```

When Trace says it finished, Claude reads the newest log in `~/setup/logs/` and the exit status
(the last line of a `script -e` log shows it; also ask Trace). Read errors from the end backwards:
`grep -nE '^chezmoi: |^E: |ERROR|failed|exit status' <log>`.

---

## Step 4: fix loop (Claude diagnoses, edits; Trace re-runs Step 3)

For each failure:

1. **Find the root cause** from the log, not a guess. Typical classes and the right fix:

   | Symptom | Likely cause | Fix |
   |---|---|---|
   | apt: repo "is not signed" / `NO_PUBKEY` / key fingerprint mismatch from `add_repo` | Vendor rotated its signing key | Get the new fingerprint from the vendor's **official** install docs, confirm it actually verifies the repo's `InRelease` or `Release.gpg` with `gpgv`, then update `key_url`/`fingerprint` in `packages.yaml` |
   | apt: "Unable to locate package X" | Package renamed or dropped in this Debian release | Check `https://qa.debian.org/madison.php?package=X`; move it under `apt.by_release` with the right name per release, or ask Trace to drop it |
   | curl 404 on a pinned `.deb` / tarball | Vendor removed that version | Find the current version on the vendor's official download page, update `versions:` |
   | R: "configuration failed for package X", missing `*.h` | Missing system `-dev` library | The error names the Debian package (e.g. `libuv1-dev`); add it to `apt.base` with an `# R package builds` comment |
   | R: "R packages failed to install" | See the first R `ERROR` above it in the log | As above |
   | pixi solve error | Conda package renamed, or version pin unsatisfiable | Check `https://prefix.dev/channels/conda-forge` / `bioconda`; adjust `pixi_global` |
   | Transient network error, 5xx | Flaky mirror | Re-run Step 3 once before changing anything |

2. **Edit only the source**: files under `~/.local/share/chezmoi/home/` (mostly
   `.chezmoidata/packages.yaml`). Every package and version lives in that one file; never add a
   package anywhere else.
3. **Check the edit before Trace re-runs**:
   - `chezmoi execute-template < ~/.local/share/chezmoi/home/.chezmoiscripts/<script>.tmpl | shellcheck -`
     (shellcheck is installed by the apply on dev/both; on desktop, `bash -n` instead)
   - for a key change: the `gpgv` verification above
   - show Trace `git -C ~/.local/share/chezmoi diff`
4. Trace re-runs Step 3. `run_onchange_` scripts re-run automatically because their content
   changed. Repeat until the apply exits 0.

If a fix needs a decision (drop a package, change an install method), stop and ask (Rule 7).

---

## Step 5: verify (Claude runs every check; Trace does the manual steps)

### 5a. Automatic checks (Claude, no sudo needed)

| Check | Command | Pass |
|---|---|---|
| Nothing pending | `chezmoi status` and `chezmoi diff \| wc -l` | both empty / 0 |
| Re-apply is a no-op | `chezmoi apply --dry-run -v` | no script would run, no file changes |
| Shell | `getent passwd $USER \| cut -d: -f7` | `/usr/bin/zsh` |
| p10k loads | `zsh -ic 'echo ${+functions[p10k]}'` | `1` |
| System python untouched | `command -v python3` | `/usr/bin/python3` |
| Commands (all types) | `command -v R Rscript pandoc claude rclone uv tldr pixi ipython` | all found |
| Commands (dev/both) | `command -v nextflow nf-test nf-core just gitleaks docker java seqkit shellcheck`, `ls /usr/sbin/sshd` | all found |
| Commands (desktop/both) | `command -v code google-chrome-stable brave-browser claude-desktop discord slack zoom obsidian rstudio igv tlmgr` | all found |
| R packages | `Rscript -e 'w<-c("BiocManager","ape","gplots","lmtest","mvtnorm","outliers","rmarkdown","TeachingDemos","ALL","DESeq2","multtest"); print(setdiff(w, rownames(installed.packages())))'` | `character(0)` |
| R binary repo | `Rscript -e 'getOption("repos")'` | `packagemanager.posit.co/cran/__linux__/<codename>/latest` |
| pixi datasci | `~/.pixi/envs/datasci/bin/python -c 'import pandas, seaborn, scipy'`; `ls ~/.local/share/jupyter/kernels/` | no error; `datasci` listed |
| Permissions | `stat -c '%a %n' ~/.ssh ~/.ssh/config ~/.config ~/.local/share` | 700 600 700 700 |
| No SSH keys in source | `git -C ~/.local/share/chezmoi ls-files \| grep -E '\.ssh/(id_\|.*key)'` | nothing |
| Desktop: fonts | `fc-list \| grep -cE 'MesloLGS NF\|Abel\|Bebas Neue\|feather'` | 7 or more |
| Desktop: themes | `ls -d ~/.local/share/themes/Orchis-Dark ~/.local/share/icons/Tela ~/.local/share/zotero/zotero ~/.TinyTeX` | all exist |
| dev/both: ssh server | `systemctl is-enabled ssh` | `enabled` |

### 5b. Manual steps (Trace, guided by Claude; Claude verifies after each)

1. Log out and back in (zsh default shell; docker group on dev/both).
   Verify: `echo $SHELL`; dev/both: `docker run --rm hello-world`.
2. `gh auth login` (GitHub.com, HTTPS, browser). Verify: `gh auth status`.
3. HPC key: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_explorer`, then `ssh-copy-id -i ~/.ssh/id_ed25519_explorer.pub explorer`.
   Verify: `ssh -o BatchMode=yes explorer true` exits 0. If `ssh-copy-id` is refused, Northeastern
   may require registering the key through Open OnDemand: log that as an issue with what worked.
4. Desktop/both: Terminal font MesloLGS NF; System Settings, Themes: Orchis-Dark and Tela.
   Verify: `gsettings get org.cinnamon.desktop.interface gtk-theme` and `icon-theme`.
5. Desktop/both: Conky and weather. Verify: `pgrep -a conky`; after a few minutes
   `test -s ~/.cache/weather.json && jq -r .name ~/.cache/weather.json` (city name only; never
   print the whole file). An unactivated new key shows an error object: wait, it's not a bug.
6. Desktop/both: Redshift running (`pgrep -a redshift-gtk`).
7. Sign-ins: Claude Desktop, Slack, Zoom, Obsidian (open the vault), Zotero (sync), VSCode
   (Settings Sync with GitHub).
8. R: open RStudio once; `library(DESeq2)` loads.

Anything that fails is an issue: fix via Step 4 if it's the repo's fault, otherwise log it
with the workaround.

---

## Step 6: log and hand back (Claude)

1. Add a new entry at the **top** of `~/.local/share/chezmoi/docs/setup-log.md` in the format
   that file defines: machine header, timings, every issue (including ones fixed in a minute),
   manual-step notes, and "Watch for next time".
2. Anything that couldn't be fixed in the repo (vendor bug, account-side step): an open issue in
   the log with the workaround.
3. If a manual step could have been automated safely, propose it in "Watch for next time"; don't
   build it now.
4. Show Trace `git -C ~/.local/share/chezmoi status` and `diff --stat`, run
   `gitleaks dir ~/.local/share/chezmoi --redact=100 --no-banner` if gitleaks is installed, and
   give the commit and push commands for Trace to run:
   ```bash
   git -C ~/.local/share/chezmoi add -A && git -C ~/.local/share/chezmoi commit -m "Setup log: <hostname> <date>"
   ```
   ```bash
   git -C ~/.local/share/chezmoi push
   ```
5. Final message to Trace: one-line result (clean or not), issue count, anything still open,
   and which manual steps remain.

Done means: Step 5a all pass, Step 5b done or logged, the log entry written, and the diff handed
to Trace.
