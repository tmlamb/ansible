#!/usr/bin/bash
# Integration test: the real dotfiles installer with a disposable HOME. No
# vault access, remote checkout, package transactions or user service changes.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
source_repo=${1:-$HOME/.dotfiles}
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
home=$fixture/home
repo=$home/.dotfiles
mkdir -p "$repo/arch"
(
    cd "$source_repo"
    git ls-files -z -- install stowdirs bin nvim personal zsh tmux sway ghostty git pi pi-broker |
        tar -cf - --null -T - | tar -xf - -C "$repo"
    cp arch/sandbox.packages arch/pnpm.versions "$repo/arch/"
)
git init -q "$repo"
printf '[defaults]\n' >"$fixture/ansible.cfg"
export HOME=$home ANSIBLE_NOCOLOR=1 ANSIBLE_CONFIG=$fixture/ansible.cfg
play=(ansible-playbook -i 'localhost,' -c local local.yml --tags dotfiles --skip-tags arch_packages
      -e ansible_become=false -e ansible_python_interpreter=/usr/bin/python3)
"${play[@]}" --check >"$fixture/preview"
[[ ! -e $home/.zshrc && ! -e $home/.local/scripts/zipline ]]
grep -q 'LINK: .zshrc' "$fixture/preview"
printf 'keep me\n' >"$home/.zshrc"
if "${play[@]}" >"$fixture/conflict" 2>&1; then exit 1; fi
grep -q 'resolve conflicts manually' "$fixture/conflict"
[[ $(<"$home/.zshrc") == 'keep me' && ! -e $home/.local/scripts/zipline ]]
mv "$home/.zshrc" "$fixture/original"
"${play[@]}" >"$fixture/apply"
grep -q 'changed=1 ' "$fixture/apply"
for path in .zshrc .gitconfig .config/sway/config .local/scripts/zipline .config/systemd/user/pi-broker.socket; do
    [[ -L $home/$path && -f $home/$path ]]
done
"${play[@]}" >"$fixture/rerun"
grep -q 'changed=0 ' "$fixture/rerun"
# The offline profile must fail before touching a workstation, even in check mode.
if ansible-playbook -i 'localhost,' -c local local.yml --tags lab --check \
    -e ansible_become=false -e ansible_python_interpreter=/usr/bin/python3 >"$fixture/lab" 2>&1; then
    exit 1
fi
grep -q 'Only --tags lab may run inside the Lab' "$fixture/lab"
printf 'Ansible preview, conflict, apply, rerun and Lab refusal passed.\n'
