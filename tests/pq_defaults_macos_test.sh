#!/usr/bin/env bash
# macOS post-quantum defaults: ssh-macos KEX snippet and Homebrew curl on PATH.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
real_home="${HOME:?HOME must be set}"

if [[ "$OSTYPE" != darwin* ]]; then
  echo "SKIP: macOS only"
  exit 0
fi

tmp_home="$(mktemp -d)"
trap 'rm -rf "$tmp_home"' EXIT

# 1) The snippet parses and puts hybrid PQ KEX first, even ahead of a later
#    host-specific override (first obtained value wins in ssh_config).
if ssh -Q kex | grep -qx mlkem768x25519-sha256; then
  cat > "$tmp_home/config" <<CONF
Include $repo_root/ssh-macos/.ssh/config.d/*.conf

Host example.test
    User someone
CONF
  kex="$(ssh -F "$tmp_home/config" -G example.test | awk '$1 == "kexalgorithms" { print $2 }')"
  first="${kex%%,*}"
  if [[ "$first" != "mlkem768x25519-sha256" ]]; then
    echo "FAIL: expected mlkem768x25519-sha256 first, got: $kex" >&2
    exit 1
  fi
  [[ ",$kex," == *",curve25519-sha256,"* ]] || { echo "FAIL: classical fallback dropped: $kex" >&2; exit 1; }
else
  echo "SKIP: local ssh lacks mlkem768x25519-sha256"
fi

# 2) .zshrc resolves curl to Homebrew's build when it is installed.
brew_curl=/opt/homebrew/opt/curl/bin/curl
if [[ -x "$brew_curl" ]]; then
  mkdir -p "$tmp_home/.cache"
  ln -s "$repo_root/zsh/.zsh_plugins.txt" "$tmp_home/.zsh_plugins.txt"
  ln -s "$real_home/.oh-my-zsh" "$tmp_home/.oh-my-zsh"
  resolved="$(
    env -i HOME="$tmp_home" PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
      SHELL="${SHELL:-/bin/zsh}" TERM="${TERM:-dumb}" LANG="${LANG:-C.UTF-8}" \
      zsh -f -c "source '$repo_root/zsh/.zshrc' >/dev/null 2>&1; command -v curl" | tail -n 1
  )"
  if [[ "$resolved" != "$brew_curl" ]]; then
    echo "FAIL: curl resolved to '$resolved', expected $brew_curl" >&2
    exit 1
  fi
else
  echo "SKIP: Homebrew curl not installed"
fi

echo "PASS"
