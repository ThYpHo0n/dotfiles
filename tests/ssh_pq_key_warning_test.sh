#!/usr/bin/env bash
# Interactive shells warn about SSH keys in ~/.ssh that are not post-quantum safe.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

tmp_home="$(mktemp -d)"
cleanup() {
  if [[ -n "${agent_pid:-}" ]]; then
    kill "$agent_pid" >/dev/null 2>&1 || true
  fi
  rm -rf "$tmp_home"
}
trap cleanup EXIT

ssh_dir="$tmp_home/.ssh"
mkdir -p "$tmp_home/.cache" "$ssh_dir"
ln -s "$repo_root/zsh/.zsh_plugins.txt" "$tmp_home/.zsh_plugins.txt"

fail() {
  echo "FAIL: $*" >&2
  echo "--- shell stderr ---" >&2
  printf '%s\n' "$warning" >&2
  exit 1
}

# Classical key pair: reported once, under the private key's name.
ssh-keygen -q -t ed25519 -N '' -f "$ssh_dir/id_ed25519"
# Passphrase-protected private key without .pub: type comes from its header.
ssh-keygen -q -t ecdsa -b 384 -N 'correct horse' -f "$ssh_dir/id_ecdsa"
rm "$ssh_dir/id_ecdsa.pub"
# Legacy PEM private key without .pub.
ssh-keygen -q -t rsa -b 2048 -m PEM -N '' -f "$ssh_dir/legacy_rsa"
rm "$ssh_dir/legacy_rsa.pub"
# Classical key kept on purpose through the allow list.
ssh-keygen -q -t ed25519 -N '' -f "$ssh_dir/id_ed25519_github"

has_mldsa=0
if ssh -Q key | grep -qx 'ssh-mldsa44-ed25519'; then
  has_mldsa=1
  ssh-keygen -q -t mldsa44-ed25519 -N '' -f "$ssh_dir/id_mldsa44_ed25519"
fi

# Files that live in ~/.ssh but are not identity keys.
cp "$ssh_dir/id_ed25519.pub" "$ssh_dir/authorized_keys"
printf 'github.com %s\n' "$(cut -d' ' -f1,2 "$ssh_dir/id_ed25519.pub")" > "$ssh_dir/known_hosts"
printf 'Host *\n    IdentityFile ~/.ssh/id_ed25519\n' > "$ssh_dir/config"
printf 'SSH_AUTH_SOCK=/nonexistent; export SSH_AUTH_SOCK;\n' > "$ssh_dir/environment-test"

printf 'SSH_PQ_ALLOW_KEYS="id_ed25519_github"\n' > "$tmp_home/.zshrc.local"

run_shell() {
  env -i \
    HOME="$tmp_home" \
    PATH="$PATH" \
    SHELL="${SHELL:-/bin/zsh}" \
    TERM=dumb \
    LANG="${LANG:-C.UTF-8}" \
    zsh -f "$@" -c "source '$repo_root/zsh/.zshrc'; print -r -- \"\${SSH_AGENT_PID:-}\"" \
    2>&1 >"$tmp_home/agent_pid"
  agent_pid="$(cat "$tmp_home/agent_pid")"
  [[ -z "$agent_pid" ]] || kill "$agent_pid" >/dev/null 2>&1 || true
  agent_pid=""
}

warning="$(run_shell -i)"

[[ "$warning" == *"not post-quantum safe"* ]] || fail "no warning in an interactive shell"
[[ "$warning" == *"id_ed25519 (ssh-ed25519)"* ]] || fail "ed25519 key pair not reported"
[[ "$warning" == *"id_ecdsa (ECDSA)"* ]] || fail "encrypted ecdsa key without .pub not reported"
[[ "$warning" == *"legacy_rsa (RSA)"* ]] || fail "PEM rsa key without .pub not reported"
[[ "$warning" != *"id_ed25519_github"* ]] || fail "allow-listed key reported"
[[ "$warning" != *"id_mldsa44_ed25519"* ]] || fail "ML-DSA key reported"
for name in authorized_keys known_hosts config environment-test; do
  [[ "$warning" != *"$name"* ]] || fail "$name reported as a key"
done
[[ "$(grep -c 'id_ed25519 ' <<<"$warning")" -eq 1 ]] || fail "id_ed25519 reported more than once"

# Non-interactive shells (scripts, scp, rsync) stay silent.
quiet="$(run_shell)"
[[ "$quiet" != *"post-quantum"* ]] || { warning="$quiet"; fail "warning in a non-interactive shell"; }

# Only PQ and allow-listed keys left: no warning.
rm -f "$ssh_dir/id_ed25519" "$ssh_dir/id_ed25519.pub" "$ssh_dir/id_ecdsa" "$ssh_dir/legacy_rsa"
warning="$(run_shell -i)"
[[ "$warning" != *"post-quantum"* ]] || fail "warning with only safe or allow-listed keys left"

if (( has_mldsa )); then
  echo "PASS"
else
  echo "PASS (ML-DSA case skipped: local ssh lacks ssh-mldsa44-ed25519)"
fi
