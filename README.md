# dotfiles

Shell, terminal, git, Homebrew and Claude Code config for macOS: zsh on Oh My Zsh and Ghostty, both in Dracula.

## Layout

| Path | Role |
|---|---|
| `zsh/.zshrc` | Oh My Zsh with the `dracula` theme and the `git`, `zsh-autosuggestions`, `you-should-use` and `zsh-syntax-highlighting` plugins, plus `zsh-completions` on `fpath`, Homebrew's `nvm`, and a `brew` wrapper that keeps `homebrew/Brewfile` in sync |
| `ghostty/config` | Ghostty: bundled `Dracula` theme over a `#0b2a35` background, Monaco 16 with `font-thicken` |
| `files/git/.gitconfig` | Global git config: identity, `main` as the default branch, `push.autoSetupRemote`, rebase-on-pull with autostash, fetch pruning, `zdiff3` conflicts, `histogram` diffs and `rerere` |
| `files/git/.gitignore_global` | Global ignores: editor backups, `.DS_Store`, `.claude/settings.local.json`, `.claude/worktrees/` |
| `homebrew/Brewfile` | Installed Homebrew formulae and casks, plus VS Code extensions, from `brew bundle dump` |
| `claude/CLAUDE.md` | Global Claude Code instructions (git conventions) |
| `defaults/`, `vars/`, `tasks/`, `meta/` | The Ansible role that sets up one user (ADR-0002); so far it sets up git config only |
| `dotfiles.yml` | Runs the role against localhost on the Mac |
| `tests/checks.yml` | Checks what a user would see after the role runs |
| `tests/linux.sh` | CI: runs the role and the checks for an admin user and the `claude` user in a fresh Ubuntu 26.04 container |
| `docs/agents` | Config for the agent skills: issue tracker, triage labels, domain docs |

## Setup

Clone to `~/github/conor-ob/dotfiles`, then run the role with Ansible (`brew install ansible`):

```sh
ansible-playbook dotfiles.yml --check --diff  # see what would change
ansible-playbook dotfiles.yml
ansible-playbook tests/checks.yml             # check the result
```

### Git config

The role clones this repo into the user's home if it isn't there, or brings an existing clone up to date (see below), then symlinks the git files into that clone (ADR-0003), so edits in the clone take effect straight away and show up in `git status`:

- `~/.gitconfig` → `files/git/.gitconfig`
- `~/.config/git/ignore` → `files/git/.gitignore_global` (git's default global ignore file, so it works wherever the clone lives)

The old one-line `[include]` stub at `~/.gitconfig` is replaced. Any other file already at either path is moved aside to `<path>.backup-<timestamp>` first, so check it for anything worth keeping.

### Keeping the clone current

Each run fast-forwards a clone that's clean and on `main` (ADR-0003), so running the role is how a machine gets the latest config. It never overwrites local work: a clone with uncommitted changes, on any other branch, with commits that aren't on `origin/main`, or that can't be fetched (offline, say) is left alone, and the run prints a warning naming the clone and why, then carries on:

```
"msg": "WARNING: left /home/claude/github/conor-ob/dotfiles alone because it has uncommitted changes"
```

Commit, push or stash the work, switch back to `main`, and run the role again.

The role's inputs, all optional:

| Variable | Default |
|---|---|
| `dotfiles_user` | the user Ansible runs as |
| `dotfiles_homebrew_owner` | `dotfiles_user` (the server sets its admin user) |
| `dotfiles_clone_dir` | `~/github/conor-ob/dotfiles`, under `dotfiles_user`'s home |
| `dotfiles_repo` | `https://github.com/conor-ob/dotfiles.git` |
| `dotfiles_branch` | `main` |

The server's playbook (in the homelab repo, still to come) will connect as the admin user and run the role once for itself and once for the `claude` user. CI does the same on every PR in a fresh Ubuntu 26.04 container, fails if a second run changes anything, then runs `tests/checks.yml` for both users. It then moves the remote on and checks that a clean clone is fast-forwarded, while clones with uncommitted changes, on another branch, or with unpushed commits are left alone with a warning.

### Everything else

The rest isn't symlinked yet; a one-line stub in each tool's own config points at this repo, so edits here take effect without copying anything:

```sh
echo 'source $HOME/github/conor-ob/dotfiles/zsh/.zshrc' > ~/.zshrc
echo 'config-file="~/github/conor-ob/dotfiles/ghostty/config"' > ~/Library/Application\ Support/com.mitchellh.ghostty/config
echo '@~/github/conor-ob/dotfiles/claude/CLAUDE.md' > ~/.claude/CLAUDE.md
```

The `.zshrc` expects [Oh My Zsh](https://ohmyz.sh) at `~/.oh-my-zsh`, with these cloned into `$ZSH_CUSTOM`:

- `themes/dracula`: [dracula/zsh](https://github.com/dracula/zsh)
- `plugins/zsh-syntax-highlighting`: [zsh-users/zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- `plugins/zsh-autosuggestions`: [zsh-users/zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- `plugins/zsh-completions`: [zsh-users/zsh-completions](https://github.com/zsh-users/zsh-completions)
- `plugins/you-should-use`: [MichaelAquilina/zsh-you-should-use](https://github.com/MichaelAquilina/zsh-you-should-use)

[nvm](https://github.com/nvm-sh/nvm) comes from Homebrew (`brew install nvm`) and keeps its Node versions in `~/.nvm`.

Install everything in the Brewfile with:

```sh
brew bundle install --file=~/github/conor-ob/dotfiles/homebrew/Brewfile
```

After any `brew install`, `uninstall`, `reinstall`, `tap` or `untap`, the `brew` wrapper in `.zshrc` re-dumps the Brewfile, so the change shows up in `git status` for you to commit or discard. VS Code extensions installed outside `brew` aren't picked up until the next dump. Global npm packages are left out, since they belong to whichever Node version nvm has active.

Reload Ghostty with Cmd+Shift+, and zsh with `exec zsh`.
