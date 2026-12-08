# dotfiles

One repo, managed by [chezmoi](https://www.chezmoi.io), that takes a fresh Debian machine to a working setup with one command. It replaces the old Make-based `dotfiles` and `dev-setup` repos (parked in `legacy/` until the migration is verified).

Each machine picks a `machine_type` the first time chezmoi runs:

| machine_type | Gets |
|---|---|
| `desktop` | Cinnamon theme and icons, Conky, Redshift, Flameshot, Syncthing, VSCode, Chrome, Brave, Claude Desktop, Discord, Slack, Zoom, Obsidian, Zotero, RStudio, TinyTeX, IGV |
| `dev` | Docker, Java, seqkit, Nextflow, nf-test, nf-core, just, Python dev tools (ruff, mypy, pre-commit, copier), gitleaks, SSH server. No desktop files. |
| `both` | Everything. Pick this for a laptop you also do pipeline work on. |

Every machine gets zsh with Oh My Zsh and Powerlevel10k, git config, `~/.ssh/config`, R (from CRAN) with your R packages (precompiled from Posit Package Manager via a managed `~/.Rprofile`), pandoc, Claude Code, rclone, `tldr`, and a pixi `datasci` environment (see below).

Tested on Debian 12 (bookworm). Debian 13 (trixie) is supported: packages that differ between releases are listed per release in `home/.chezmoidata/packages.yaml`, and upgrading the OS makes the next `chezmoi apply` install the right ones.

---

## New machine

> **With Claude Code:** follow Step 0 of [`NEW_MACHINE_SETUP.md`](NEW_MACHINE_SETUP.md), then tell Claude Code to work through it. It runs the steps below with you, fixes and logs any problems in [`docs/setup-log.md`](docs/setup-log.md), and hands you the diff to commit.

1. Update the system:
   ```bash
   sudo apt update && sudo apt upgrade
   ```
2. Install curl and git (skip if present):
   ```bash
   sudo apt install curl git
   ```
3. Install chezmoi and apply this repo. Answer the machine type prompt.
   ```bash
   sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply tracelail/dotfiles
   ```
4. Answer the local prompts. These are stored only in `~/.config/chezmoi/chezmoi.toml` on this machine, never in git:
   - Git commit email
   - Desktop only: OpenWeatherMap API key and city ID (see below), Redshift latitude and longitude, network interface for Conky (the default is detected)
5. Sign in to GitHub (this also sets up git credentials):
   ```bash
   gh auth login
   ```
   Choose GitHub.com, HTTPS, login with web browser.
6. SSH key for the Northeastern HPC (one key per machine, never copied between machines):
   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_explorer
   ssh-copy-id -i ~/.ssh/id_ed25519_explorer.pub explorer
   ```
   Then `ssh explorer`.
7. Log out and back in (default shell is now zsh; docker group on dev machines). Open a terminal and check the Powerlevel10k prompt. Set the terminal font to **MesloLGS NF**: Terminal, Preferences, Profile, Text, uncheck "Use the system fixed width font".
8. Desktop: start `redshift-gtk` (it also autostarts on login). Then System Settings, Themes:
   - Applications and Desktop: `Orchis-Dark`
   - Icons: `Tela`
9. Sign in to the apps that need it: `claude` (Claude Code), Claude Desktop, Slack, Zoom, Obsidian (open your vault), Zotero (sign in to sync).
10. Confirm nothing is out of sync. This must print nothing:
   ```bash
   chezmoi diff
   ```

### Python for data work: pixi instead of conda

There is no conda. pixi uses the same conda-forge and bioconda packages, but keeps each environment isolated and only puts the commands you choose on your PATH.

- Quick analysis anywhere: `ipython` runs from the global `datasci` environment (pandas, numpy, scipy, seaborn). In VSCode or Jupyter, pick the kernel **Python (datasci, pixi)**.
- A project: `pixi init`, then `pixi add pandas seaborn`, then `pixi run python script.py` or `pixi shell` (like `conda activate`, but per folder). The `pixi.toml` and `pixi.lock` files make it reproducible.
- Add a package to the global environment: `pixi global add --environment datasci <package>`, and add it to `packages.yaml` so new machines get it too.

### Reaching a dev machine from the desktop

`dev` and `both` machines run an SSH server. To connect from the desktop (or from VSCode Remote-SSH), add a `Host` entry for the dev machine to `home/private_dot_ssh/private_config` in this repo, then generate a key on the desktop and copy it over with `ssh-copy-id`.

---

## OpenWeatherMap (Conky weather)

Guide: https://malformed-blog.blogspot.com/2025/02/how-to-apply-theme.html

1. Create a free account at https://openweathermap.org and verify your email.
2. Profile, My API Keys: copy the key. **A new key can take a few hours to activate.**
3. City ID: search for your city on https://old.openweathermap.org (the new site no longer shows IDs) and copy the number at the end of the URL, `https://old.openweathermap.org/city/XXXXXXX`.
4. Give both to chezmoi when prompted. To change them later, edit `~/.config/chezmoi/chezmoi.toml`, then run `chezmoi apply`.

---

## Day to day

| Task | Command |
|---|---|
| Edit a managed file | `chezmoi edit ~/.zshrc` then `chezmoi apply` |
| See what would change | `chezmoi diff` |
| Pull a change you made directly to a file back into the repo | `chezmoi re-add ~/.zshrc` |
| Pull repo changes and apply them | `chezmoi update` |
| Go to the repo | `chezmoi cd` |

Packages and pinned versions are listed only in `home/.chezmoidata/packages.yaml`. Editing a list re-runs the script that installs it on the next `chezmoi apply`.

---

## Troubleshooting

- **Conky has a black background:** set `own_window_argb_visual = false` in `Mimosa.conf` (already the default here).
- **Weather shows the wrong city:** `rm ~/.cache/weather.json`, then restart Conky (`~/.config/conky/Mimosa/start.sh`).
- **Conky icons show as squares:** the font cache is stale. Run `fc-cache -f ~/.local/share/fonts`.
- **No network stats in Conky:** the interface name is wrong. Check `ip route show default`, then fix `net_interface` in `~/.config/chezmoi/chezmoi.toml` and `chezmoi apply`.
- **`pixi`, `uv` or a tool is "not found" right after install:** open a new terminal.
- **Docker "permission denied":** log out and back in after the first apply.

---

## Layout

```
dotfiles/
├── .chezmoiroot              # tells chezmoi the source state is in home/
├── legacy/                   # old Make setup, kept until the migration is verified
└── home/
    ├── .chezmoi.toml.tmpl    # machine_type and local-only prompts
    ├── .chezmoiignore        # skips desktop files on dev machines; never manages SSH keys
    ├── .chezmoidata/packages.yaml
    ├── .chezmoiexternal.toml.tmpl   # Oh My Zsh, Powerlevel10k, MesloLGS NF
    ├── .chezmoitemplates/    # shared script preamble
    ├── .chezmoiscripts/      # apt, user tools, desktop apps and themes
    ├── dot_zshrc, dot_p10k.zsh
    ├── private_dot_config/   # git, conky, redshift, autostart (private_ = mode 700)
    ├── private_dot_local/private_share/fonts/
    └── private_dot_ssh/private_config
```

---

## References

| Component | Source |
|---|---|
| chezmoi | https://www.chezmoi.io (see "Install packages declaratively" in the user guide) |
| Oh My Zsh | https://ohmyz.sh |
| Powerlevel10k | https://github.com/romkatv/powerlevel10k |
| Conky Mimosa theme, by closebox73 | https://www.gnome-look.org/p/1869486 |
| Conky Mimosa install guide | https://malformed-blog.blogspot.com/2025/02/how-to-apply-theme.html |
| Orchis GTK theme, by vinceliuice | https://www.gnome-look.org/p/1357889 |
| Tela icons, by vinceliuice | https://github.com/vinceliuice/Tela-icon-theme |
| Redshift | https://github.com/jonls/redshift |
| pixi | https://pixi.sh |
| uv | https://docs.astral.sh/uv |
| gitleaks | https://github.com/gitleaks/gitleaks |
| Docker on Debian | https://docs.docker.com/engine/install/debian |
