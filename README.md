# Dotfiles

Managed with [GNU Stow](https://www.gnu.org/software/stow/).

```text
claude     shared Claude Code settings, hooks, and sound effects
codex      shared Codex configuration and personal skills
git        global git configuration
ghostty    Ghostty terminal settings
pi         shared Pi agent extensions, skills, and theme
ssh-macos  post-quantum SSH key exchange defaults (macOS only)
zsh        shared Zsh configuration, theme, and plugin list
```

## Support Targets

- macOS workstation
- Debian/Ubuntu workstation
- Debian/Ubuntu headless/server environments such as a homelab box

The shared shell config is intentionally portable. Machine-specific paths, secrets, cloud SDK installs, and personal aliases belong in local untracked override files.

## Dependencies

### Required on all machines

- `git`
- `stow`
- `zsh`
- `oh-my-zsh`
- `antidote`

### Optional

- `claude` (Claude Code CLI)
- `codex`
- `pnpm`
- `lsd` for the enhanced `ls` alias
- `fzf`
- `keychain` to bootstrap a local SSH/GPG agent when no agent is already present
- `gpg`
- `Hack Nerd Font` for the prompt and Ghostty font setup
- `ghostty` for desktop/workstation machines

## Install Packages

### macOS

Install [Homebrew](https://brew.sh/) first, then:

```bash
brew install stow antidote git zsh curl fzf lsd gnupg pinentry-mac keychain
brew install --cask font-hack-nerd-font
```

Install `oh-my-zsh` separately if it is not already present.

### Debian / Ubuntu

For workstations:

```bash
sudo apt update
sudo apt install -y git stow zsh curl fzf keychain gnupg
```

Install `antidote` in your home directory (run this as your normal user, without
`sudo`):

```bash
git clone --depth=1 https://github.com/mattmc3/antidote.git "${ZDOTDIR:-$HOME}/.antidote"
```

The shared `zsh/.zshrc` sources this user-local installation automatically.
`zsh-antidote` is an Arch/AUR package name and is not available from the
standard package repositories on many Debian/Ubuntu releases.

Install `oh-my-zsh` separately if it is not already present.

Optional workstation packages:

```bash
sudo apt install -y lsd
```

Ghostty and Nerd Font setup are optional on Debian/Ubuntu and are not required for server usage.

## Usage

Clone the repo and use `stow` from the repository root:

```bash
git clone git@github.com:ThYpHo0n/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### Recommended Stow Profiles

For a Debian/Ubuntu server or homelab host:

```bash
stow zsh git codex claude pi
```

For a workstation with Ghostty installed:

```bash
stow zsh git codex claude ghostty pi
```

On macOS, also stow `ssh-macos` (see [Post-quantum defaults](#post-quantum-defaults-macos)).

### Post-quantum defaults (macOS)

Apple's `ssh` prefers `ecdh-sha2-nistp256` and `/usr/bin/curl` uses LibreSSL, so
both negotiate classical key exchange even with servers that support ML-KEM.

- `zsh` puts Homebrew's `curl` (OpenSSL 3.5, `X25519MLKEM768`) ahead of
  `/usr/bin/curl` when it is installed.
- `ssh-macos` ships `~/.ssh/config.d/pq-kex.conf`, which moves
  `mlkem768x25519-sha256` and `sntrup761x25519-sha512` to the front of
  `KexAlgorithms`. `~/.ssh/config` stays local and untracked; include the
  snippet from its very first line, before any `Host` block:

```bash
mkdir -p ~/.ssh/config.d   # so Stow links the file, not the whole directory
stow ssh-macos
printf 'Include ~/.ssh/config.d/*.conf\n\n' | cat - ~/.ssh/config > ~/.ssh/config.new \
  && mv ~/.ssh/config.new ~/.ssh/config && chmod 600 ~/.ssh/config
ssh -v -T git@github.com 2>&1 | grep 'kex: algorithm'   # expect mlkem768x25519-sha256
```

Do not stow `ssh-macos` on Linux: OpenSSH before 9.9 (Ubuntu 24.04, Debian
bookworm) rejects the `mlkem768x25519-sha256` name and refuses to run. Linux
OpenSSH 9.0+ already prefers post-quantum key exchange by default.

This covers key exchange only. Post-quantum login keys (see
[Post-quantum SSH key warning](#post-quantum-ssh-key-warning)) need OpenSSH
10.6 on both ends. Apple's `ssh` (10.5 at the time of writing) can't create or
use them, so on macOS the warning stays until you use Homebrew's `openssh`.
Homebrew's `ssh-add` has no `--apple-use-keychain`, so keep Apple's on `PATH`
if you rely on the Keychain.

### Enable the pre-push hook

Installers append machine-local lines to whatever rc file they find, which in a
stow'd repo is the shared one. This hook keeps them out of the remote. Run once
per clone:

```bash
git config --local core.hooksPath .githooks
```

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
Stowing `codex` creates `~/.codex/skills`, which is the shared home for personal
skills that should exist everywhere.

If `~/.codex` does not exist yet on a machine, create it before running
`stow codex` so Stow links `skills` inside the existing Codex home instead of
turning the whole `~/.codex` path into a symlink:

```bash
mkdir -p ~/.codex
stow codex
```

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

Stowing `pi` links `~/.pi/agent` to [`pi/.pi/agent`](pi/.pi/agent). The extensions
are adapted from [davis7dotsh/my-pi-setup](https://github.com/davis7dotsh/my-pi-setup):
`github-dark-default` theme, a custom footer (`ui-customization` + `model-info` +
`git-info`), background terminals, subagents, workflows, an ask-user tool, `fd`/`rg`
search, summaries, and clipboard copy. Upstream revision: `73bf4d8`.

Pi discovers extensions from `~/.pi/agent/extensions/` on startup, so nothing needs
registering. Each extension carries its own dependencies, so install at the root
**and** per extension:

```bash
cd ~/.pi/agent
npm ci
for e in extensions/*/; do
  if [ -f "$e/package-lock.json" ]; then npm ci --prefix "$e" || break; fi
done
npm run check && npm run format:check && npm test
```

Use Node.js 22.19 or newer. `npm test` runs local tests; `npm run test:live`
starts authenticated Claude/Codex sessions and can incur model usage charges.

Runtime state stays untracked: credentials, sessions, model caches, the `fd`/`rg`
binaries under `bin/`, and every `node_modules`. `skills/` is the same
content-addressed symlink farm as Codex, so only the two skills shipping with the
extensions are tracked.

`settings.json` mixes the theme with per-machine runtime keys, so it is untracked.
On a new machine:

```bash
cp ~/.pi/agent/settings.json.example ~/.pi/agent/settings.json
```

The example sets the theme and defaults to the local `mtplx` provider, whose
definition lives in the untracked `models.json` (see below). Drop the
`defaultProvider`/`defaultModel` keys on a machine without that server, or pass
`--provider`/`--model` per run.

`models.json` holds provider definitions and is untracked, because it mixes
endpoints and credentials with machine-local availability. A local
OpenAI-compatible server is configured there as:

```json
{ "providers": { "mtplx": { "baseUrl": "http://127.0.0.1:8000/v1", "api": "openai-completions" } } }
```

## Claude Code Settings

The tracked Claude package lives at [`claude/.claude/`](claude/.claude/).
Stowing `claude` creates `~/.claude/settings.json` and symlinks for each hook
script inside `~/.claude/hooks/`.

If `~/.claude` does not exist yet on a machine, create it before running
`stow claude` so Stow links individual items inside the existing Claude home
instead of turning the whole `~/.claude` path into a symlink:

```bash
mkdir -p ~/.claude ~/.claude/hooks
stow claude
```

Creating `~/.claude/hooks` before stowing ensures per-file symlinks so that
plugin-managed files (like skill hooks) and local-only files (like sound
effects) can coexist in the same directory without touching the dotfiles repo.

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
the stowed `.gitignore` already leaves out of the repo:

| Overlay | Location | Loaded by |
| --- | --- | --- |
| Standing instructions for one setup | `~/.claude/rules/<setup>.md` | Claude Code loads user-level rules from `~/.claude/rules/` on every project |
| Session-start probes (credential state, internal tools) | `~/.claude/session-facts.d/<name>` (executable) | `session-facts.sh` runs each one and adds its output lines |
| Words that must never appear in tracked files | `~/.config/dotfiles/private-terms` | `bin/check-shared-config-hygiene.sh` and the pre-push hook |

Keep the overlays in a private repo or in your employer's tooling; this repo
only documents the slots.

### Claude machine-specific overrides

Claude Code deep-merges `~/.claude/settings.local.json` over `settings.json`.

```bash
cp ~/dotfiles/claude/.claude/settings.local.json.example ~/.claude/settings.local.json
```

Use `settings.local.json` for:

- machine-specific permission grants (MCP, Notion, Slack, etc.)
- sound effect hooks (audio files and playback commands are local-only)
- host-specific model or plugin overrides

## Local Machine Overrides

### Git identity

The shared git config in [`git/.gitconfig`](git/.gitconfig) includes `~/.gitconfig.local`.

```bash
cp ~/dotfiles/git/.gitconfig.local.example ~/.gitconfig.local
```

Then edit `~/.gitconfig.local` with your name, email, signing key, and any machine-specific Git tooling.

### Zsh host-specific settings

The shared Zsh config sources `~/.zshrc.local` if it exists.

```bash
cp ~/dotfiles/zsh/.zshrc.local.example ~/.zshrc.local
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
- If `ghostty` is not installed, skip `stow ghostty`.
- If you want one machine to use `gpg-agent` as its SSH agent, keep that override in `~/.zshrc.local` on that machine.
- If you SSH from Ghostty into a remote host, the `xterm-ghostty` terminfo may be missing. The shell auto-falls back to `xterm-256color`. To enable full features, run this from your local machine: `infocmp -x xterm-ghostty | ssh <host> tic -x -`
- WSL-specific behavior stays isolated to WSL and does not affect normal Debian/Ubuntu hosts.

Inspired by [aeolyus/dotfiles](https://github.com/aeolyus/dotfiles)
