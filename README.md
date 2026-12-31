# Arch workstation provisioning

Ansible is the primary installer. Run it as the target desktop user, **not** with `sudo ansible-playbook`. Start from a fully upgraded Arch system with Git, OpenSSH, Ansible and `community.general` available. The playbook does not refresh pacman databases independently of a system upgrade.

## Dotfiles and sandbox

Use a trusted `~/.dotfiles` checkout with `install --list-packages`, `arch/sandbox.packages` and `arch/pnpm.versions`. Deploy those dotfiles changes before using this playbook on a new machine. The `dotfiles` tag alone assumes SSH access is already configured. Without an existing checkout it clones `main` on apply; check mode does not fetch code. Existing checkouts are left at their current revision unless you explicitly pass `-e dotfiles_update=true` (optionally `-e dotfiles_revision=<commit>`).

```sh
cd ~/ansible
ansible-playbook local.yml --tags dotfiles --check -K
ansible-playbook local.yml --tags dotfiles -K
ansible-playbook local.yml --tags node,zsh -K
# Install managed Pi on the host, prepare the VM, then enable the broker:
bash ~/.dotfiles/bin/.local/lib/zipline/vm.sh install
ansible-playbook local.yml --tags sandbox
ansible-playbook local.yml --tags doctor
# Optional on machines used for local release checks:
ansible-playbook local.yml --tags release_tools --check -K
ansible-playbook local.yml --tags release_tools -K
```

- `dotfiles`: read the effective package list from the clone, install missing packages with Ansible's pacman module, then run `stowdirs --apply` as the user. `--check` previews only. The default workstation selection includes Git identity, Sway and Ghostty; review these before applying. Use `-e dotfiles_folders=bin,pi-broker,pi,tmux,nvim,zsh,personal` for development profiles only. Compare and back up conflicting files manually. Nothing deletes `.zshrc` or writes a competing global Git config. A paired `/usr/local` Neovim build is retained; otherwise use Arch Neovim. The playbook no longer removes `~/neovim`.
- `node`: install bootstrap tools, preserve an existing `~/.local/bin/node` or bootstrap Node 24, and seed Corepack from the same pnpm pins as the sandbox tests. `--tags corepack` repeats just that last step with an existing runtime. Global npm tools are separate from pnpm. Existing alternate shims are not removed automatically.
- `zsh`: clone the framework and plugins without invoking an installer that changes `.zshrc`. Run `p10k configure` yourself. Restore Neovim plugins and Mason tools separately as described in `~/.dotfiles/docs/sandbox-recovery.md`.
- `release_tools`: opt-in only. Install Gitleaks, OSV-Scanner and uv from Arch, then the reviewed Semgrep version in a user-owned uv tool environment. Existing Semgrep binaries are checked on apply, never automatically replaced. If the version differs, review `tasks/release-tools.yml` before changing the pin or your installation. Arch package versions follow the workstation's package database. This tag does not scan repositories, enable services or download advisory databases.
- Zipline runs Docker, Compose and Buildx inside each workspace VM. The separate host Docker setup in `tasks/docker.yml` is not a prerequisite.
- `sandbox`: opt-in only, even on a full run. Checks runtime and unit paths, enables the **user** socket, and runs `sandbox doctor`. It does not restart an active broker or handle model credentials. `doctor` runs just the read-only checks.

`lab` is reserved for the offline Zipline Lab installer. Use `zl lab reset` (GitHub `dev`, falling back to `main` if absent) or `zl lab reset --hard` (GitHub `main` onto local `dev`) from the workstation, not `ansible-playbook --tags lab` on the host. The installer stages an explicit list of playbooks and tasks (never this entire checkout), runs `local.yml --tags lab` as the non-root guest user and reuses `dotfiles`, `node-setup` and `zsh-setup` against a verified read-only package seed. The profile selects headless Stow links and keeps provider services, personal SSH setup and desktop tasks off. `local.yml` rejects this tag on the workstation and refuses other profiles inside the Lab. The seed is not available after installation. The Lab works on a partial `dev` checkout. With the optional host GitHub App enabled, use `git push origin dev` and `gh pr create --base main --head dev -t 'Title' -b 'Summary'` inside the attached Lab. Never grant the guest GitHub credentials. Merge on GitHub and pull `main` manually. See `~/.dotfiles/docs/zipline-lab.md` for prerequisites and recovery.

The workstation tags above avoid unrelated workstation tasks. The untagged play still provisions personal SSH material, desktop software, projects and other services; review those tasks and provide any required vault password separately. The standalone dotfiles installer is a recovery option, not an additional step in Ansible provisioning.

`bash tests/dotfiles.sh` checks preview, conflicts, apply and idempotence in a temporary home using the local dotfiles checkout. It skips pacman, services and personal tasks.

# Installed utilities

## imv

```bash
# Opening images
imv image1.png another_image.jpeg a_directory

# Opening a directory recursively
imv -r Photos

# Opening images via stdin
find . -type f -name "*.svg" | imv

# Open an image fullscreen
imv -f image.jpeg

# Viewing images in a random order
find . -type f -name "*.png" | shuf | imv
```

## wl-clipboard

```bash
# Copying text to the clipboard
echo "Hello, World!" | wl-copy

# Pasting text from the clipboard
wl-paste

# Copying an image to the clipboard
cat image.png | wl-copy

# Pasting an image from the clipboard
wl-paste > output_image.png
```
