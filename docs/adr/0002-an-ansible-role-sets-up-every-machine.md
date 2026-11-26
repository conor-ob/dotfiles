# An Ansible role sets up every machine

Agreed 2026-11-11.

This repo is an Ansible role that sets up one user on one machine: Homebrew and the Brewfiles, Oh My Zsh and its plugins, the config symlinks and the Claude Code plugins. The Mac runs it with `ansible-playbook dotfiles.yaml` against localhost. The server's own playbook pulls the role from `git+https://github.com/conor-ob/dotfiles` at `main` and runs it once for each user. The same code sets up both machines, with the same dry run (`--check --diff`) and safe re-runs.

The role's `tasks/`, `defaults/` and `meta/` sit at the top of the repo, which is what pulling a role straight from git needs. The config itself moves under `files/` (`zsh/`, `git/`, `claude/`, `ghostty/`, `homebrew/`).

## Considered options

- **Manual steps in the README**, the setup until now. Rejected: they drift between machines, and the server has two users to set up.
- **An `install.sh` script** that the server's playbook also calls. Rejected: making every step safe to re-run would be hand-written, and there's no dry run. The server's playbook moved off a shell script for the same reasons.
- **chezmoi**, a tool built for dotfiles across several machines. Rejected: its strengths are templating files per machine and pulling secrets into them, and this repo has neither. Its files are the same on every machine (ADR-0001) and none of them are secret. It also can't install apt packages, set up Homebrew on Linux or configure a second user, so the server would need Ansible as well, and the Mac would be set up by different code from the server. Revisit if per-machine differences grow, if secrets end up in this repo, or if a machine Ansible can't reach is added.

## Consequences

- Ansible is needed on the Mac before anything else. A fresh Mac is set up from three README steps: install Homebrew, `brew install ansible`, then clone this repo and run `ansible-playbook dotfiles.yaml`. No bootstrap script.
- The server's playbook tracks `main` with no version tags. A merged change reaches the server on its next playbook run.
- System-level tasks on Linux (apt packages, installing Homebrew) run with `become`. The playbook connects as the admin user, which has sudo. The `claude` user never runs the role itself.
- macOS system preferences (Dock, Finder, key repeat) are out of scope for now. They can be added to the role later.
