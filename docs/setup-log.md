# Setup log

One entry per machine set up from this repo, **newest first**. Claude Code writes an entry at the
end of `NEW_MACHINE_SETUP.md` (Step 6). Read this file before setting up a new machine: open
issues and "Watch for next time" items are the known rough edges.

## Entry format

```markdown
## <hostname>, <YYYY-MM-DD>

| Field | Value |
|---|---|
| Debian | <VERSION_ID> (<codename>), <arch> |
| machine_type | desktop / dev / both |
| Repo | <branch> @ <short commit> at start |
| chezmoi | <version> |
| Hardware | <RAM>, <free disk> |
| Apply runs | <n> (first: <minutes> min) |
| Result | clean / clean after fixes / open issues |

### Issues
#### <n>. <short title>
- **Symptom:** exact error line(s), no secrets
- **Root cause:** what was actually wrong
- **Fix:** what changed (file and field), or workaround if not fixable in the repo
- **Verified by:** the check that now passes
- **Status:** fixed in repo / workaround / open

### Manual steps
- Anything notable while doing Step 5b (e.g. HPC key registration route).

### Watch for next time
- Things likely to break again (vendor key rotations, pinned versions), or automation ideas.
```

---

## Migration build and container tests, 2026-12-05 to 2026-12-06

Not a real machine: issues found while building the repo and testing it in `debian:12` and
`debian:13` Docker containers (`dev` and `both`). Recorded so they are not rediscovered.

| Field | Value |
|---|---|
| Debian | 12 (bookworm) and 13 (trixie), amd64, containers |
| machine_type | dev, both |
| Repo | chezmoi-migration @ 8e06f89 |
| chezmoi | 2.74.2 |
| Result | clean after fixes |

### Issues
#### 1. CRAN repo "is not signed"
- **Symptom:** `E: The repository 'https://cloud.r-project.org/bin/linux/debian bookworm-cran40/ InRelease' is not signed.`
- **Root cause:** CRAN's Debian signing key 95C0FAF3… expired 2026-11-15; repo now signed by BA4EE5DE858FFFA7CFD8563908FC7B745769E9E4. CRAN also moved to `-cran46` suites for R 4.6.
- **Fix:** `packages.yaml` `apt_repos.cran`: new key, keyring `/etc/apt/keyrings/cran_debian.asc`, suite `{codename}-cran46`. Verified with `gpgv` against `bookworm-cran46` and `trixie-cran46` `InRelease`.
- **Status:** fixed in repo.

#### 2. rmarkdown failed to install
- **Symptom:** `ERROR: configuration failed for package 'fs'` (`uv.h: No such file or directory`), then `R packages failed to install: rmarkdown`.
- **Root cause:** `fs` (needed by sass, bslib, rmarkdown) builds against libuv.
- **Fix:** `libuv1-dev` added to `apt.base`.
- **Status:** fixed in repo.

#### 3. R packages slow to install (~20 min compiling)
- **Root cause:** CRAN ships source only on Linux.
- **Fix:** Posit Package Manager binaries via `.chezmoitemplates/r-repos.R` (used by `~/.Rprofile` and the R script). Bioconductor is still source on Posit, so DESeq2 and friends compile. Debian 13 got more binaries than 12 (61 vs 45 of 78).
- **Status:** fixed in repo.

#### 4. ~/.ssh/config group-writable on Debian 13
- **Symptom:** `-rw-rw-r--` on trixie (umask 002 default).
- **Fix:** source renamed to `private_dot_ssh/private_config` (mode 600).
- **Status:** fixed in repo.

#### 5. chezmoi would loosen ~/.config, ~/.local, ~/.local/share to 755
- **Fix:** `private_dot_config`, `private_dot_local/private_share` (700).
- **Status:** fixed in repo.

### Watch for next time
- Vendor signing keys rotate (CRAN did, 2026-11). A fingerprint mismatch from `add_repo` means
  look up the vendor's current key in their official docs and verify it with `gpgv`; never skip the check.
- Pinned versions (pandoc, Slack, Obsidian, RStudio, Orchis, Tela, gitleaks, p10k) can vanish
  from vendor download servers. Bump in `versions:`.
- RStudio's .deb officially targets Debian 13; it ran on 12 in testing but is unsupported there.
- Desktop apps were only install-tested in a container: launching, sign-ins, Conky, themes and
  fonts are first verified on a real machine.
- `ssh-copy-id explorer` is unverified; Northeastern may require Open OnDemand key registration.
