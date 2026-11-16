# dotfiles

Shell, terminal, git, Homebrew and Claude Code config for the Mac and the server: zsh on Oh My Zsh and Ghostty, both in Dracula.

## Layout

| Path | Role |
|---|---|
| `files/zsh/.zshrc` | Oh My Zsh with the `dracula` theme and the `git`, `zsh-autosuggestions`, `you-should-use` and `zsh-syntax-highlighting` plugins, plus `zsh-completions` on `fpath`, Homebrew's `nvm`, and, on the Mac, a `brew` wrapper that keeps the Brewfiles in sync |
| `files/ghostty/config` | Ghostty (Mac-only): bundled `Dracula` theme over a `#0b2a35` background, Monaco 16 with `font-thicken` |
| `files/git/.gitconfig` | Global git config: identity, `main` as the default branch, `push.autoSetupRemote`, rebase-on-pull with autostash, fetch pruning, `zdiff3` conflicts, `histogram` diffs and `rerere` |
| `files/git/.gitignore_global` | Global ignores: editor backups, `.DS_Store`, `.claude/settings.local.json`, `.claude/worktrees/` |
| `files/homebrew/Brewfile` | Shared Homebrew formulae and taps, for every machine (ADR-0004) |
| `files/homebrew/Brewfile.mac` | Mac-only: casks, Mac App Store apps, VS Code extensions and formulae kept off Linux, such as `ansible` |
| `files/homebrew/split-brewfile` | Sorts a `brew bundle dump` into the two Brewfiles, for the `brew` wrapper |
| `files/claude/settings.json` | Claude Code settings: permissions, model, and the plugins and marketplaces every skill comes from (ADR-0006) |
| `files/claude/CLAUDE.md` | Global Claude Code instructions (git conventions) |
| `defaults/`, `vars/`, `tasks/`, `meta/` | The Ansible role that sets up one user (ADR-0002); it sets up zsh, git config, Homebrew packages and Claude Code |
| `dotfiles.yml` | Runs the role against localhost on the Mac |
| `tests/checks.yml` | Checks what a user would see after the role runs |
| `tests/split-brewfile.sh` | CI: sorts each fixture dump in `tests/split-brewfile/` and compares the Brewfiles with what's expected |
| `tests/linux.sh` | CI: runs the role and the checks for an admin user and the `claude` user in a fresh Ubuntu 26.04 container |
| `docs/agents` | Config for the agent skills: issue tracker, triage labels, domain docs |

## Setup

Clone to `~/github/conor-ob/dotfiles`, then run the role with Ansible (`brew install ansible`):

```sh
ansible-playbook dotfiles.yml --check --diff  # see what would change
ansible-playbook dotfiles.yml
ansible-playbook tests/checks.yml             # check the result
```

### Config files

The role clones this repo into the user's home if it isn't there, or brings an existing clone up to date (see below), then symlinks each config file into that clone (ADR-0003), so edits in the clone take effect straight away and show up in `git status`:

- `~/.zshrc` → `files/zsh/.zshrc`
- `~/.gitconfig` → `files/git/.gitconfig`
- `~/.config/git/ignore` → `files/git/.gitignore_global` (git's default global ignore file, so it works wherever the clone lives)
- `~/.claude/settings.json` → `files/claude/settings.json`
- `~/.claude/CLAUDE.md` → `files/claude/CLAUDE.md`
- On the Mac only, `~/Library/Application Support/com.mitchellh.ghostty/config` → `files/ghostty/config`

The old one-line stubs (`source ...` in `~/.zshrc`, `[include]` in `~/.gitconfig`, `@...` in `~/.claude/CLAUDE.md`, `config-file=...` in Ghostty's config) are replaced. Any other file already at one of these paths is moved aside to `<path>.backup-<timestamp>` first, so check it for anything worth keeping.

### zsh

The role clones [Oh My Zsh](https://ohmyz.sh) to `~/.oh-my-zsh`, and the theme and plugins `.zshrc` loads into `~/.oh-my-zsh/custom`, wherever they're missing:

- `themes/dracula`: [dracula/zsh](https://github.com/dracula/zsh), linked as `themes/dracula.zsh-theme` where Oh My Zsh looks for it
- `plugins/zsh-autosuggestions`: [zsh-users/zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- `plugins/you-should-use`: [MichaelAquilina/zsh-you-should-use](https://github.com/MichaelAquilina/zsh-you-should-use)
- `plugins/zsh-syntax-highlighting`: [zsh-users/zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- `plugins/zsh-completions`: [zsh-users/zsh-completions](https://github.com/zsh-users/zsh-completions)

Oh My Zsh updates itself; the theme and plugins stay at whatever they were cloned at. On Linux, the role also installs zsh with apt and makes it the user's login shell.

`.zshrc` gets Homebrew's location from Homebrew itself (`$HOMEBREW_PREFIX`, set by `brew shellenv` in `~/.zprofile`, or from `brew` on `PATH` or in Homebrew's default locations), so it works under `/opt/homebrew` and `/home/linuxbrew/.linuxbrew` alike. [nvm](https://github.com/nvm-sh/nvm) loads from there and keeps its Node versions in `~/.nvm`. [Vite+](https://viteplus.dev) loads from `~/.config/vite-plus/env` where it's installed. Without Homebrew, nvm or Vite+, the shell skips them silently.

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

The server's playbook (in the homelab repo, still to come) will connect as the admin user and run the role once for itself and once for the `claude` user. CI does the same on every PR in a fresh Ubuntu 26.04 container, fails if a second run changes anything or leaves either clone with changes, then runs `tests/checks.yml` for both users: their config links, zsh as their login shell, a login shell that starts with nothing on stderr and has the theme and all five plugins loaded, with `brew` as Homebrew's own command, unwrapped, nvm, `gh` and `pnpm` running from it, `claude` running from the `claude-code` apt package, and every plugin enabled in the shared settings installed. No Claude login is needed. It also checks Homebrew is owned by the admin user, `brew bundle check` passes against the shared `Brewfile`, and `brew install` fails for the `claude` user without changing anything. `Brewfile.mac` is replaced with one that fails if anything reads it. It then moves the remote on and checks that a clean clone is fast-forwarded, while clones with uncommitted changes, on another branch, or with unpushed commits are left alone with a warning.

A second CI job runs `tests/split-brewfile.sh`, which sorts each fixture dump in `tests/split-brewfile/` and compares the two Brewfiles with what's expected, then sorts the same dump again and checks nothing changes.

### Homebrew

Homebrew packages are in two Brewfiles (ADR-0004): the shared `files/homebrew/Brewfile`, for every machine, and `files/homebrew/Brewfile.mac`, for the Mac only. The role installs them from its own copy of this repo with `brew bundle install`, as the Homebrew owner (`dotfiles_homebrew_owner`), whichever user it's setting up:

- On the Mac, Homebrew comes from [its installer](https://brew.sh) before the role first runs, in `/opt/homebrew`. The role installs both Brewfiles.
- On Linux, the role installs Homebrew's prerequisites (`build-essential`, `procps`, `curl`, `file`) with apt, then installs Homebrew in its default location, `/home/linuxbrew/.linuxbrew`, owned by the Homebrew owner, and installs the shared `Brewfile` only. `Brewfile.mac` is never read.

Each run installs what's missing and upgrades what's outdated, so a run reports changes whenever a package has a new release. On the server the admin user owns Homebrew (ADR-0005): every user can run what's installed, but for any other user, such as `claude`, `brew install`, `upgrade` and `uninstall` fail without changing anything. A new tool reaches the server through a PR to the shared `Brewfile` and the next role run.

On the Mac, after any `brew install`, `uninstall`, `remove`, `rm`, `reinstall`, `tap` or `untap`, the `brew` wrapper in `.zshrc` re-dumps what's installed and `split-brewfile` sorts it into the two files, so the change shows up in `git status` for you to commit or discard:

- casks, `mas` apps and VS Code extensions go to `Brewfile.mac`
- a formula already in `Brewfile.mac` stays there, so moving a formula there by hand is a one-off decision
- every other formula and tap goes to the shared `Brewfile`, so new tools reach the server by default
- anything no longer installed is dropped from whichever file had it

Each entry keeps its place in the dump, so a dump with nothing new changes nothing. VS Code extensions installed outside `brew` aren't picked up until the next dump. Global npm packages are left out, since they belong to whichever Node version nvm has active. On Linux the wrapper is off: Homebrew there only ever matches the shared `Brewfile` in git.

### Claude Code

Claude Code comes from each machine's package manager, on the stable channel (ADR-0007), and is updated by our own update runs, not by Claude Code itself:

- On the Mac, it's the `claude-code` cask in `Brewfile.mac`.
- On Linux, the role adds Anthropic's apt `stable` repository at `/etc/apt/sources.list.d/claude-code.list`, with its signing key at `/etc/apt/keyrings/claude-code.asc`, and installs the `claude-code` package once for every user. The run fails if the key's fingerprint isn't the one Anthropic publishes, `31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE`.

Every skill comes from a plugin enabled in `files/claude/settings.json` under `enabledPlugins` (ADR-0006). For each user, the role adds every marketplace listed under `extraKnownMarketplaces` that Claude Code doesn't have yet, then runs `claude plugin install` for every enabled plugin that isn't installed, so re-running it changes nothing. The default `claude-plugins-official` marketplace is listed there too: Claude Code writes any marketplace it adds into `settings.json`, so listing them all keeps the clone clean.

Since `settings.json` is linked, enabling a plugin or changing a setting in Claude Code on any machine changes the clone, ready to commit. Claude Code rewrites `"model": "opus"` as `"opus[1m]"` whenever it saves the file, so the shared file says `opus[1m]` to begin with. The `autoMode` block Claude Code generates is kept out of it, since it describes one machine.

Logging in is manual, once per user on each machine:

```sh
claude auth login
```

Reload Ghostty with Cmd+Shift+, and zsh with `exec zsh`.
