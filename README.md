# dotfiles

An Ansible role that gives one user the same user setup on every machine, the Mac and the server (ADR-0001, ADR-0002). Run it again at any time: a second run changes nothing unless the repo, the machine or an upstream release did.

## What it sets up

For the user it's run for, on one machine:

- **Homebrew packages** from the shared `Brewfile` everywhere, plus `Brewfile.mac` on the Mac. On Linux it installs Homebrew too.
- **zsh** on [Oh My Zsh](https://ohmyz.sh) with the Dracula theme and the `git`, `zsh-autosuggestions`, `you-should-use`, `zsh-syntax-highlighting` and `zsh-completions` plugins. On Linux it installs zsh and makes it the login shell.
- **git config**: identity, `main` as the default branch, rebase-on-pull and the global ignores.
- **Claude Code** (from the `claude-code` cask on the Mac, Anthropic's apt package on Linux), its shared settings and instructions, and every plugin those settings enable.
- **Ghostty's config**, on the Mac only.
- **A clone of this repo** at `~/github/conor-ob/dotfiles` that every config file is symlinked into (ADR-0003), kept up to date on each run.

## Setting up a fresh Mac

1. Install Homebrew with [its installer](https://brew.sh), and follow what it prints to add `brew shellenv` to `~/.zprofile`. Once the role has run, `~/.zshenv` puts Homebrew on `PATH` too (ADR-0009), but leave the line in place: it keeps Homebrew ahead of the system folders in login shells.
2. Install Ansible:

   ```sh
   brew install ansible
   ```

3. Clone this repo and run the playbook:

   ```sh
   git clone https://github.com/conor-ob/dotfiles.git ~/github/conor-ob/dotfiles
   cd ~/github/conor-ob/dotfiles
   ansible-playbook dotfiles.yaml
   ```

Then [log in](#logging-in), and open a new Ghostty window.

## Running it

From the clone:

```sh
ansible-playbook dotfiles.yaml --check --diff  # dry run: show what would change, change nothing
ansible-playbook dotfiles.yaml                 # apply it
ansible-playbook tests/checks.yaml             # check the result
```

`dotfiles.yaml` runs the role against localhost for the user running it. Run it to pick up the latest config from `main`, or after changing the role. Before merging a change that touches the Mac, do all three on the Mac: CI only runs Linux.

Reload Ghostty with Cmd+Shift+, and zsh with `exec zsh`.

## Keeping clones current

Each run fast-forwards a clone that's clean and on `main` (ADR-0003), so running the role is how a machine gets the latest config. It never overwrites local work: a clone with uncommitted changes, on any other branch, with commits that aren't on `origin/main`, or that can't be fetched (offline, say) is left alone, and the run prints a warning naming the clone and why, then carries on:

```
"msg": "WARNING: left /home/claude/github/conor-ob/dotfiles alone because it has uncommitted changes"
```

Commit, push or stash the work, switch back to `main`, and run the role again.

Config files are symlinks into the clone, and the `brew` wrapper writes the Brewfiles there, so a change made on any machine, by hand, by the wrapper or by Claude Code, shows up in that clone's `git status`, ready to commit and open a PR from.

## Mac-only

Everything is shared unless it can't exist on Linux. Mac-only, and never touched on the server:

- `Brewfile.mac`: casks (including Ghostty, Karabiner-Elements, 1Password and its CLI, and the `claude-code` cask), Mac App Store apps, VS Code extensions, and formulae kept off Linux, such as `ansible`
- Ghostty's config
- the `brew` wrapper in `.zshrc` that keeps the Brewfiles in sync

## Logging in

Logins aren't automated. Once per user on each machine:

```sh
claude auth login
gh auth login
```

## The server

The server's playbook (in the homelab repo, still to come) will pull this role from `git+https://github.com/conor-ob/dotfiles` at `main`, with no version tags, so `main` must always pass CI. It connects as the admin user, which has sudo, and runs the role twice: once for the admin user and once for the `claude` user, with the admin user as the Homebrew owner both times (ADR-0005). The `claude` user never runs the role itself.

The role's inputs, all optional and the same for any caller:

| Variable | Default |
|---|---|
| `dotfiles_user` | the user Ansible runs as |
| `dotfiles_homebrew_owner` | `dotfiles_user` (the server sets its admin user) |
| `dotfiles_clone_dir` | `~/github/conor-ob/dotfiles`, under `dotfiles_user`'s home |
| `dotfiles_repo` | `https://github.com/conor-ob/dotfiles.git` |
| `dotfiles_branch` | `main` |

Something like:

```yaml
- name: Set up the server's users
  hosts: server
  roles:
    - role: dotfiles
      vars:
        dotfiles_user: admin
        dotfiles_homebrew_owner: admin
    - role: dotfiles
      vars:
        dotfiles_user: claude
        dotfiles_homebrew_owner: admin
```

## Layout

| Path | Role |
|---|---|
| `files/zsh/.zshenv` | Read by every zsh: Homebrew on `PATH` via `brew shellenv`, `PATH` and `fpath` kept free of duplicates, and Vite+ (ADR-0009) |
| `files/zsh/.zshrc` | Oh My Zsh with the `dracula` theme and the `git`, `zsh-autosuggestions`, `you-should-use` and `zsh-syntax-highlighting` plugins, plus `zsh-completions` on `fpath`, Homebrew's `nvm`, and, on the Mac, a `brew` wrapper that keeps the Brewfiles in sync |
| `files/ghostty/config` | Ghostty (Mac-only): bundled `Dracula` theme over a `#0b2a35` background, Monaco 16 with `font-thicken` |
| `files/git/.gitconfig` | Global git config: identity, `main` as the default branch, `push.autoSetupRemote`, rebase-on-pull with autostash, fetch pruning, `zdiff3` conflicts, `histogram` diffs and `rerere` |
| `files/git/.gitignore_global` | Global ignores: editor backups, `.DS_Store`, `.claude/settings.local.json`, `.claude/worktrees/` |
| `files/homebrew/Brewfile` | Shared Homebrew formulae and taps, for every machine (ADR-0004) |
| `files/homebrew/Brewfile.mac` | Mac-only: casks, Mac App Store apps, VS Code extensions and formulae kept off Linux, such as `ansible` |
| `files/homebrew/split-brewfile` | Sorts a `brew bundle dump` into the two Brewfiles, for the `brew` wrapper |
| `files/claude/settings.json` | Claude Code settings: permissions, model, and the plugins and marketplaces every skill comes from (ADR-0006) |
| `files/claude/CLAUDE.md` | Global Claude Code instructions (git conventions) |
| `defaults/`, `vars/`, `tasks/`, `meta/` | The Ansible role that sets up one user (ADR-0002) |
| `dotfiles.yaml` | Runs the role against localhost on the Mac |
| `tests/checks.yaml` | Checks what a user would see after the role runs |
| `tests/split-brewfile.sh` | CI: sorts each fixture dump in `tests/split-brewfile/` and compares the Brewfiles with what's expected |
| `tests/linux.sh` | CI: runs the role and the checks for an admin user and the `claude` user in a fresh Ubuntu 26.04 container |
| `docs/adr` | The decisions behind the role |
| `docs/agents` | Config for the agent skills: issue tracker, triage labels, domain docs |

## How it works

### Config files

The role clones this repo into the user's home if it isn't there, or brings an existing clone up to date, then symlinks each config file into that clone (ADR-0003), so edits in the clone take effect straight away and show up in `git status`:

- `~/.zshrc` → `files/zsh/.zshrc`
- `~/.zshenv` → `files/zsh/.zshenv`
- `~/.gitconfig` → `files/git/.gitconfig`
- `~/.config/git/ignore` → `files/git/.gitignore_global` (git's default global ignore file, so it works wherever the clone lives)
- `~/.claude/settings.json` → `files/claude/settings.json`
- `~/.claude/CLAUDE.md` → `files/claude/CLAUDE.md`
- On the Mac only, `~/Library/Application Support/com.mitchellh.ghostty/config` → `files/ghostty/config`

A file already at one of these paths is moved aside to `<path>.backup-<timestamp>` first, so check it for anything worth keeping.

### zsh

The role clones Oh My Zsh to `~/.oh-my-zsh`, and the theme and plugins `.zshrc` loads into `~/.oh-my-zsh/custom`, wherever they're missing:

- `themes/dracula`: [dracula/zsh](https://github.com/dracula/zsh), linked as `themes/dracula.zsh-theme` where Oh My Zsh looks for it
- `plugins/zsh-autosuggestions`: [zsh-users/zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- `plugins/you-should-use`: [MichaelAquilina/zsh-you-should-use](https://github.com/MichaelAquilina/zsh-you-should-use)
- `plugins/zsh-syntax-highlighting`: [zsh-users/zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- `plugins/zsh-completions`: [zsh-users/zsh-completions](https://github.com/zsh-users/zsh-completions)

Oh My Zsh updates itself; the theme and plugins stay at whatever they were cloned at. On Linux, the role also installs zsh with apt and makes it the user's login shell.

`.zshenv` puts Homebrew on `PATH` in every shell, interactive or not, so `sudo -iu <user> <cmd>` and `ssh <machine> '<cmd>'` find its tools too (ADR-0009). It gets Homebrew's location from Homebrew itself, by running `brew shellenv` from `brew` on `PATH` or in Homebrew's default locations, so it works under `/opt/homebrew` and `/home/linuxbrew/.linuxbrew` alike, and for a user who doesn't own Homebrew. It also keeps only the first copy of anything on `PATH` or `fpath` twice, such as from the Mac's own `brew shellenv` line in `~/.zprofile`, which the role leaves alone. `.zshrc` uses the `$HOMEBREW_PREFIX` it sets. [nvm](https://github.com/nvm-sh/nvm) loads from Homebrew and keeps its Node versions in `~/.nvm`. [Vite+](https://viteplus.dev) loads from `~/.config/vite-plus/env` where it's installed. Without Homebrew, nvm or Vite+, the shell skips them silently.

### Homebrew

Homebrew packages are in two Brewfiles (ADR-0004): the shared `files/homebrew/Brewfile`, for every machine, and `files/homebrew/Brewfile.mac`, for the Mac only. The role installs them from its own copy of this repo (on the Mac, the clone, which each run fast-forwards first) with `brew bundle install`, as the Homebrew owner (`dotfiles_homebrew_owner`), whichever user it's setting up:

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

### CI

On every PR and push to `main`, `tests/linux.sh` runs the role for an admin user and the `claude` user in a fresh Ubuntu 26.04 container, fails if a second run changes anything or leaves either clone with changes, then runs `tests/checks.yaml` for both users: their config links, zsh as their login shell, a login shell that starts with nothing on stderr and has the theme and all five plugins loaded, with `brew` as Homebrew's own command, unwrapped, nvm, `gh` and `pnpm` running from it, nothing on `PATH` twice in an interactive login shell, and `gh`, `node` and `pnpm` also running from `zsh -c` and `zsh --login -c` started from a bare environment, as `ssh <machine> '<cmd>'` and `sudo -iu` start them, `claude` running from the `claude-code` apt package, and every plugin enabled in the shared settings installed. No Claude login is needed. It also checks Homebrew is owned by the admin user, `brew bundle check` passes against the shared `Brewfile`, and `brew install` fails for the `claude` user without changing anything. `tests/linux.sh` also runs `sudo -iu <user> gh --version` for both users, the command that failed on the first server install. `Brewfile.mac` is replaced with one that fails if anything reads it. It then moves the remote on and checks that a clean clone is fast-forwarded, and that a run from the clone, the way the Mac runs it, installs a formula the fast-forward added in that same run. Clones with uncommitted changes, on another branch, or with unpushed commits are left alone with a warning, and one left alone still installs its own Brewfiles.

A second CI job runs `tests/split-brewfile.sh`, which sorts each fixture dump in `tests/split-brewfile/` and compares the two Brewfiles with what's expected, then sorts the same dump again and checks nothing changes.
