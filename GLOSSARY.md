# dotfiles

The developer environment this repo sets up, the same on every machine.

## Language

**Machine**:
A computer this repo sets up: the Mac or the server.
_Avoid_: host, device

**Mac**:
The MacBook, where new tools are tried first.

**Server**:
The Ubuntu Server home server. Its users get the same setup as the Mac, minus anything Mac-only.

**User setup**:
Everything the role gives one user: Homebrew packages, zsh with Oh My Zsh, git config, Claude Code config and plugins.
_Avoid_: environment (too vague), install

**Admin user**:
The server's own user, with sudo. It owns Homebrew on the server and is the user Ansible connects as.

**Homebrew owner**:
The one user that can change what Homebrew has installed on a machine: the admin user on the server, and the user being set up on the Mac. Every other user can only run what's installed.

**`claude` user**:
The server user that Claude Code sessions run as, with no sudo. It gets the same user setup as the admin user.

**Role**:
This repo, run as an Ansible role. It sets up one user on one machine.
_Avoid_: install script, bootstrap

**Clone**:
The checkout of this repo at `~/github/conor-ob/dotfiles` that each user's config files are symlinked into.

**Shared**:
Applies to every machine. The default for everything in this repo.

**Mac-only**:
Can't exist on Linux: casks, Mac App Store apps, VS Code extensions, Ghostty, Karabiner.
_Avoid_: optional, desktop
