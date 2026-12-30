# Dotfiles

## Setup

[mise](https://mise.jdx.dev/) manages the packages, shell dependencies and
links in this checkout. Keep the clone where you want the links to point.

Install Git and [mise](https://mise.jdx.dev/getting-started.html) first.
The group layout needs mise 2026.11.12 or newer.
On macOS, use [Homebrew](https://brew.sh/) and `brew install git mise`.
On Debian or Ubuntu, put `mise` on your `PATH` and use an account with sudo
access for missing apt packages.

```bash
git clone https://github.com/ThYpHo0n/dotfiles.git ~/dotfiles
cd ~/dotfiles
mise trust
mise setup
```

Run as your normal user. Review the checkout before trusting it. Use
`mise setup --dry-run` to preview a run. Open a new Zsh session afterward and
run `deps` to check the required and optional tools.

| Machine | Command | Platform-specific setup |
| --- | --- | --- |
| macOS workstation | `mise setup` | Homebrew bundle, Hack Nerd Font, Ghostty config and [SSH defaults](#post-quantum-defaults-macos) |
| Debian or Ubuntu server | `mise setup` | apt packages and a user-local Antidote checkout |
| Debian or Ubuntu workstation | `mise -E workstation setup` | Server setup plus `lsd` and Ghostty config |
| Any work machine | `mise setup` after [marking it](#skill-defaults-on-work-machines) | Adds the work skill defaults |

Every profile installs Oh My Zsh, links the Git and Zsh config, theme, plugin
list, Claude, Codex and Pi files, and puts `ccw` in `~/.local/bin`. Zsh activates
mise before reading `~/.zshrc.local`. [The Node LTS default](mise/.config/mise/conf.d/dotfiles.toml)
lives in a mise `conf.d` fragment so your own `config.toml` and project
versions take precedence. Setup installs Pi's locked dependencies.
Claude Code, Codex, pnpm and the Ghostty app are optional. Supply your own
credentials, [Git identity and host overrides](#local-machine-overrides).

### Updating and migrating from GNU Stow

Pull changes in the original clone and run the same setup command again.
Stow is no longer required. [mise.toml](mise.toml) maps the existing package
directories to dotfile groups. Only Git-tracked files get deployed, with
relative links for individual files so other plugins and local state can coexist.

Existing Stow links to this checkout work in place. If Stow linked a whole
directory, [the migration hook](bin/prepare-dotfiles.py) expands it and keeps
any local files accessible through links to their old locations. Leave those
files in place until you have moved the data out of the checkout.
The preview skips hooks, so it can flag `~/.config` as a conflict if Stow
linked it to this clone's `ghostty/.config`. Setup handles that link.
Back up and reconcile conflicting files or links to other checkouts before retrying.

On an already provisioned machine, `mise setup --only dotfiles` applies
the links, local defaults and Git hook without installing packages or npm
dependencies. This assumes Python 3 and Oh My Zsh are already installed.
Use the same `-E workstation` flag on a Linux desktop, unless it is
[marked as a work machine](#skill-defaults-on-work-machines).
Run `mise dot status --missing` to check for drift. `mise dot unapply --group ghostty` removes
the Ghostty links if you stop using that profile.

### Post-quantum defaults (macOS)

Apple's `ssh` prefers `ecdh-sha2-nistp256` and `/usr/bin/curl` uses LibreSSL, so
both negotiate classical key exchange even with servers that support ML-KEM.

- `zsh` puts Homebrew's `curl` (OpenSSL 3.5, `X25519MLKEM768`) ahead of
  `/usr/bin/curl` when it is installed.
- On macOS, setup links `~/.ssh/config.d/pq-kex.conf` and prepends
  `Include ~/.ssh/config.d/*.conf` to `~/.ssh/config` if missing. The file
  stays local. If you already have this line, keep it before any `Host`
  or `Match` block so the snippet takes precedence.

```bash
ssh -G github.com | grep '^kexalgorithms '
```

Expect `mlkem768x25519-sha256` first. Linux skips the snippet because
OpenSSH before 9.9 on Ubuntu 24.04 and Debian bookworm rejects the name.

This covers key exchange only. Post-quantum login keys (see
[Post-quantum SSH key warning](#post-quantum-ssh-key-warning)) need OpenSSH
10.6 on both ends. Apple's `ssh` (10.5 at the time of writing) can't create or
use them, so on macOS the warning stays until you use Homebrew's `openssh`.
Homebrew's `ssh-add` has no `--apple-use-keychain`, so keep Apple's on `PATH`
if you rely on the Keychain.

### Pre-push hook

Setup enables `.githooks` for this clone unless you already have a
`core.hooksPath`. If you maintain your own hooks, call `.githooks/pre-push`
from your pre-push hook to run the same checks.

[`bin/check-shared-config-hygiene.sh`](bin/check-shared-config-hygiene.sh)
scans the commits being pushed and reports findings as `file:line`; the
[`config-hygiene`](codex/.codex/skills/config-hygiene/SKILL.md) skill moves them
into the `.local` overrides.

The same check can watch for words that belong to one setup only (an employer
name, an internal CLI, a private host). List them as extended regexes, one per
line, in `~/.config/dotfiles/private-terms`; the file is private and stays
outside the repo, and without it the check is off. Run
`bin/check-shared-config-hygiene.sh` by hand to scan the working tree.

## Codex Skills

The tracked Codex package lives at [`codex/.codex/skills`](codex/.codex/skills).
Setup links the tracked personal skills into `~/.codex/skills` alongside
the skills installed by the skill manager. Credentials stay local.
Mise seeds missing events in `~/.codex/hooks.json`. Existing lists of handlers
stay intact, including any added by other integrations. If you already have
a `PreToolUse` list, compare it with the [shared hooks](codex/.codex/hooks.json)
to pick up changes.

Add each skill as its own directory containing `SKILL.md`:

```text
codex/.codex/skills/
  my-skill/
    SKILL.md
```

Use the dotfiles-managed skills directory for personal portable skills. If a
skill later needs plugin packaging, marketplace metadata, scripts, or broader
distribution, split it into a Codex plugin at that point instead of storing it
under dotfiles.

## Pi

Setup links the tracked files from [`pi/.pi/agent`](pi/.pi/agent) into
`~/.pi/agent`. The extensions
are adapted from [davis7dotsh/my-pi-setup](https://github.com/davis7dotsh/my-pi-setup):
`github-dark-default` theme, a custom footer (`ui-customization` + `model-info` +
`git-info`), background terminals, subagents, workflows, an ask-user tool, `fd`/`rg`
search, summaries, and clipboard copy. Upstream revision: `73bf4d8`.

Pi discovers extensions from `~/.pi/agent/extensions/` on startup.
Setup runs `npm ci` at the root and in each extension with a tracked lockfile.
The checkout and the installed extensions share these dependencies.
Run `mise pi:check` to typecheck, check formatting and run local tests.
The separate `npm run test:live` in `pi/.pi/agent` starts authenticated
Claude/Codex sessions and can incur model usage charges.

Credentials, sessions, downloaded binaries, model caches and `node_modules`
stay untracked. On first setup, mise seeds `settings.json` with the shared
theme and leaves existing settings alone. See
[`settings.json.example`](pi/.pi/agent/settings.json.example) if you also
run the local `mtplx` provider.

`models.json` holds provider definitions and is untracked, because it mixes
endpoints and credentials with machine-local availability. A local
OpenAI-compatible server is configured there as:

```json
{ "providers": { "mtplx": { "baseUrl": "http://127.0.0.1:8000/v1", "api": "openai-completions" } } }
```

## Claude Code Settings

The tracked Claude package lives at [`claude/.claude/`](claude/.claude/).
Setup links `~/.claude/settings.json`, the shared instructions, agents and
individual hooks. Other files in `~/.claude/hooks` stay local.

The shared settings assume `node` is on `PATH` (for the HUD status line).
Sound effect hooks and audio files are not tracked and should be configured
per-machine in `settings.local.json`.

### Tracked hooks

`settings.json` registers these scripts from `claude/.claude/hooks/`:

| Event | Script | What it does |
| --- | --- | --- |
| `PreToolUse` on `gh pr create` | `check-issue-ref.sh` | Lists open issues the branch name points at so the PR body can close them |
| `PostToolUse` on `gh pr create` | `pr-created.sh` | Reads the PR back from GitHub (title, body, linked issues) and injects the definition-of-done checklist |
| `Stop` | `pr-not-done.sh` | If this session pushed or opened a PR that has failing checks, unresolved review threads or conflicts, blocks the stop once with the list; repeats only when the PR state changes |
| `SessionStart` | `session-facts.sh` | Reports an open PR on the current branch, read-only `.github`/`.claude` directories and a missing git identity, then appends whatever the probes in `~/.claude/session-facts.d/` print |

Command filters use the `if` field (`"Bash(gh pr create*)"`); a matcher such
as `Bash(gh pr create*)` is treated as a regex against the tool name and never
fires. The standing instructions the hooks enforce live in
[`claude/.claude/CLAUDE.md`](claude/.claude/CLAUDE.md).

### Work vs private setups

This repo is public and serves work, private and homelab machines alike, so
the tracked Claude config is generic: it names no employer, no internal tool
and no harness. Everything tied to one setup lives in untracked files that
the package’s `.gitignore` keeps out of the repo.

| Overlay | Location | Loaded by |
| --- | --- | --- |
| Standing instructions for one setup | `~/.claude/rules/<setup>.md` | Claude Code loads user-level rules from `~/.claude/rules/` on every project |
| Session-start probes (credential state, internal tools) | `~/.claude/session-facts.d/<name>` (executable) | `session-facts.sh` runs each one and adds its output lines |
| Words that must never appear in tracked files | `~/.config/dotfiles/private-terms` | `bin/check-shared-config-hygiene.sh` and the pre-push hook |

Keep the overlays in a private repo or in your employer's tooling; this repo
only documents the slots.

### Skill defaults on work machines

Skills stay as their upstream publishes them, installed by a skill manager.
What differs on work machines lives in `work/<skill>-defaults/SKILL.md`, such as
[the models `council` runs](work/council-defaults/SKILL.md). It names no employer,
so it can be tracked here. Mark a machine once, in `~/.config/mise/miserc.local.toml`:

```toml
env = ["work"]
```

On a Linux workstation use `["workstation", "work"]` and drop the `-E` flag,
which would replace this list. `mise setup` then links the file into
`~/.claude/rules/` for Claude Code and `~/.agents/skills/` for Codex. The Codex
link works even where a host sets its own `CODEX_HOME`. Other machines get
neither link and keep the skills' own defaults.

To change a model, edit that file and push. The links point into the checkout,
so a `git pull` on each machine is enough. To override another skill, add
`work/<skill>-defaults/SKILL.md` and its two links in [`mise.work.toml`](mise.work.toml),
then run `mise setup`. Keep that name: Codex may list skills by name only, so the
name is what prompts it to open the file. That is a strong hint, not a guarantee;
Claude Code always loads the file.

When a machine stops being a work machine, remove the links before the mark.
Setup leaves them in place otherwise, and you would have to delete them by hand:

```bash
mise dot unapply ~/.claude/rules/council-defaults.md ~/.agents/skills/council-defaults
```

### Claude machine-specific overrides

Claude Code deep-merges `~/.claude/settings.local.json` over `settings.json`.

```bash
cp -i ~/.claude/settings.local.json.example ~/.claude/settings.local.json
```

Use `settings.local.json` for:

- machine-specific permission grants (MCP, Notion, Slack, etc.)
- sound effect hooks (audio files and playback commands are local-only)
- host-specific model or plugin overrides

## Local Machine Overrides

### Git identity

The shared git config in [`git/.gitconfig`](git/.gitconfig) includes `~/.gitconfig.local`.

```bash
cp -i ~/.gitconfig.local.example ~/.gitconfig.local
```

Then edit `~/.gitconfig.local` with your name, email, signing key, and any machine-specific Git tooling.

### Zsh host-specific settings

The shared Zsh config sources `~/.zshrc.local` if it exists.

```bash
cp -i ~/.zshrc.local.example ~/.zshrc.local
```

Use `~/.zshrc.local` for:

- private paths
- workstation-only tools
- host-specific aliases
- host-specific SSH or GPG agent overrides
- secrets or local environment variables such as `KUBECONFIG` or vault password files

Examples that belong in the local override instead of the shared tracked config:

- `~/workspace` aliases
- Google Cloud SDK or Rancher Desktop paths
- iCloud/Obsidian paths
- homelab-specific kubeconfig paths
- machine-specific `gpg-agent` SSH socket integration

### Post-quantum SSH key warning

Interactive shells warn about every SSH key in `~/.ssh` that is not post-quantum
safe. Only hybrid ML-DSA keys pass, so far `ssh-mldsa44-ed25519` from OpenSSH
10.6. Ed25519, ECDSA, RSA and FIDO (`sk-`) keys are all listed. A private key is
judged by its `.pub` when one exists. Otherwise the type is read from its
unencrypted header, so no passphrase is asked for.

```text
warning: these SSH keys in ~/.ssh are not post-quantum safe:
  id_ed25519 (ssh-ed25519)
  Replace them with: ssh-keygen -t mldsa44-ed25519 (needs OpenSSH 10.6+)
  To keep one on purpose, add its file name to SSH_PQ_ALLOW_KEYS in ~/.zshrc.local
```

Some classical keys are still needed. GitHub, for example, accepts no ML-DSA
keys yet. List those in `~/.zshrc.local`:

```bash
SSH_PQ_ALLOW_KEYS="id_ed25519_github"
```

To use the hybrid key with servers that support it, list it first in
`~/.ssh/config` and keep a classical key as the fallback for older servers:

```text
Host *
    IdentityFile ~/.ssh/id_mldsa44_ed25519
    IdentityFile ~/.ssh/id_ed25519
```

## Notes for macOS

- The shared `zsh/.zshrc` auto-loads SSH passphrases from the macOS Keychain into the launchd-managed agent on shell startup.
- To store a key's passphrase in the Keychain for the first time: `ssh-add --apple-use-keychain ~/.ssh/id_ed25519`
- After that one-time step, new shells load the passphrase automatically and SSH operations (including `git pull`) will not prompt.

## Notes for Debian/Ubuntu Servers

- The shared `zsh/.zshrc` avoids GUI-only Linux assumptions so remote shells start cleanly on headless systems.
- In SSH sessions with agent forwarding, the shared shell preserves the forwarded `SSH_AUTH_SOCK` instead of replacing it with a server-local agent, even if the socket probe fails during shell startup.
- When no agent is already available, the shared shell bootstraps a local agent with `keychain` if installed, otherwise falls back to `ssh-agent`.
- If `lsd` is not installed, the shell falls back to the platform `ls`.
- The default Linux setup leaves Ghostty alone.
- If you want one machine to use `gpg-agent` as its SSH agent, keep that override in `~/.zshrc.local` on that machine.
- If you SSH from Ghostty into a remote host, the `xterm-ghostty` terminfo may be missing. The shell auto-falls back to `xterm-256color`. To enable full features, run this from your local machine: `infocmp -x xterm-ghostty | ssh <host> tic -x -`
- WSL-specific behavior stays isolated to WSL and does not affect normal Debian/Ubuntu hosts.

Inspired by [aeolyus/dotfiles](https://github.com/aeolyus/dotfiles)
