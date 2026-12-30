#!/usr/bin/env bash
# Exercise real mise, without using the caller's home, Git config or tools cache.
set -euo pipefail

cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/test home"
mkdir -p "$HOME/dotfiles"
git ls-files -z | tar -cf - --null -T - | tar -xf - -C "$HOME/dotfiles"
cd "$HOME/dotfiles"
git init -q
git add -f .

run_mise() {
    env -i HOME="$HOME" PATH="$PATH" MISE_OFFLINE=1 mise "$@"
}
setup() {
    run_mise setup --only dotfiles --yes "$@"
}
run_mise trust

# Stow could link an entire directory or individual files. Preserve both the
# effective settings and the untracked state inside a nested directory link.
ln -s dotfiles/git/.gitconfig "$HOME/.gitconfig"
ln -s dotfiles/claude/.claude "$HOME/.claude"
mkdir -p "$HOME/.pi" "$HOME/.codex" "$HOME/.ssh"
ln -s ../dotfiles/pi/.pi/agent "$HOME/.pi/agent"
echo local > "$HOME/.claude/hooks/local"
mkdir "$HOME/.claude/rules"
echo local > "$HOME/.claude/rules/local.md"
echo '{"theme":"personal"}' > "$HOME/.pi/agent/settings.json"
echo token > "$HOME/.codex/auth.json"
echo ignored > codex/.codex/ignored
echo '# private' > "$HOME/.zshrc.local"
echo 'Host private' > "$HOME/.ssh/config"

setup --dry-run
[[ ! -e "$HOME/.zshrc" && -L "$HOME/.claude" ]]
# This parent is shared by two groups. Only a real run executes the
# migration hook that expands the old Ghostty link.
if [[ "$OSTYPE" == darwin* ]]; then
    ln -s dotfiles/ghostty/.config "$HOME/.config"
fi
setup
[[ "$(git config --local core.hooksPath)" == .githooks ]]
[[ ! -L "$HOME/.codex/hooks.json" ]]
cmp codex/.codex/hooks.json "$HOME/.codex/hooks.json"
jq '.hooks.PreToolUse += [{"matcher": "local", "hooks": []}]' codex/.codex/hooks.json > "$HOME/expected.json"
cp "$HOME/expected.json" "$HOME/.codex/hooks.json"
git config --local core.hooksPath custom
setup
cmp "$HOME/expected.json" "$HOME/.codex/hooks.json"
[[ "$(git config --local core.hooksPath)" == custom ]]
[[ ! -L "$HOME/.claude" && ! -L "$HOME/.pi/agent" && ! -L "$HOME/.codex" ]]
[[ "$(cat "$HOME/.claude/hooks/local")" == local ]]
[[ "$(cat "$HOME/.pi/agent/settings.json")" == '{"theme":"personal"}' ]]
[[ "$(cat "$HOME/.codex/auth.json")" == token && ! -e "$HOME/.codex/ignored" ]]
[[ "$(cat "$HOME/.zshrc.local")" == '# private' ]]
[[ "$HOME/.local/bin/ccw" -ef bin/ccw && -x "$HOME/.local/bin/ccw" ]]

groups=(git zsh claude codex pi ghostty mise)
if [[ "$OSTYPE" == darwin* ]]; then
    groups+=(ssh-macos)
    [[ "$(cat "$HOME/.ssh/config")" == $'Include ~/.ssh/config.d/*.conf\nHost private' ]]
    [[ "$(stat -f %Lp "$HOME/.ssh/config")" == 600 ]]
else
    [[ ! -e "$HOME/.config/ghostty/config" ]]
    run_mise -E workstation setup --only dotfiles --yes
    [[ ! -e "$HOME/.ssh/config.d/pq-kex.conf" ]]
    [[ "$(cat "$HOME/.ssh/config")" == 'Host private' ]]
fi

while IFS= read -r -d '' file; do
    target="$HOME/${file#*/}"
    [[ -L "$target" && "$target" -ef "$file" ]] || {
        echo "Wrong or missing link for $file" >&2
        exit 1
    }
done < <(git ls-files -z -- "${groups[@]}" ':!codex/.codex/hooks.json')

# Work defaults reach only machines that opt in, and stay without a flag.
claude_defaults="$HOME/.claude/rules/council-defaults.md"
codex_defaults="$HOME/.agents/skills/council-defaults"
[[ ! -e "$claude_defaults" && ! -e "$codex_defaults" ]]
echo 'env = ["work"]' > "$HOME/.config/mise/miserc.local.toml"
setup
# Again: the migration hook must not expand a directory link mise manages.
setup
[[ -L "$claude_defaults" && "$claude_defaults" -ef work/council-defaults/SKILL.md ]]
[[ -L "$codex_defaults" && "$codex_defaults" -ef work/council-defaults ]]
[[ "$(cat "$HOME/.claude/rules/local.md")" == local ]]

# A conflicting file or link belongs to the user.
rm "$HOME/.zshrc"
echo local > "$HOME/.zshrc"
if setup; then exit 1; fi
[[ "$(cat "$HOME/.zshrc")" == local ]]
mv "$HOME/.zshrc" "$HOME/other"
ln -s other "$HOME/.zshrc"
if setup; then exit 1; fi
[[ "$(readlink "$HOME/.zshrc")" == other ]]
echo "PASS: mise setup"
