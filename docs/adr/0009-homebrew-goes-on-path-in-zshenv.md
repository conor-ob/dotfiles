# Homebrew goes on PATH in .zshenv

Agreed 2026-12-07.

The role links `~/.zshenv` to `files/zsh/.zshenv`, which runs `brew shellenv` unless `$HOMEBREW_PREFIX` is already set. It finds `brew` on PATH or in Homebrew's default locations, so it also works for a user who doesn't own Homebrew, such as `claude` on the server (ADR-0005). `.zshrc` no longer looks for Homebrew itself.

zsh reads `~/.zshenv` in every shell, `~/.zprofile` only in login shells, and `~/.zshrc` only in interactive ones. Homebrew used to go on PATH in `.zshrc`, so the server's non-interactive shells couldn't find `gh`, `node`, `pnpm` or anything else from the shared Brewfile: `sudo -iu claude gh auth login` is a login shell, and `ssh <server> '<cmd>'` is neither.

`.zshenv` also marks `path` and `fpath` unique (`typeset -U`), so a directory added twice keeps only its first place.

## Considered options

- **`~/.zprofile`.** Homebrew's installer suggests it. Rejected: it covers `sudo -iu`, but not `ssh <server> '<cmd>'` or scripts run with `zsh -c`. The Mac's `~/.zprofile` also holds the user's own lines, such as OrbStack's, so the role can't link it.
- **Add a `brew shellenv` line to `~/.zprofile` on Linux only.** Rejected: it still misses shells that aren't login shells, and editing a file in place makes the role own part of a file it can't see the rest of.

## Consequences

- On the Mac, the existing `~/.zprofile` is left alone. Its `brew shellenv` runs after `.zshenv` in a login shell and moves Homebrew back in front of the system folders that macOS's `/etc/zprofile` puts first. `typeset -U` drops the second copy.
- Anything already in `~/.zshenv` is moved to a backup the first time the role links it. Vite+'s installer adds a line there, so the shared `.zshenv` loads Vite+ too. An installer that appends to `~/.zshenv` again writes through the link into the clone, which then shows up in `git status`, and the role leaves that clone alone until it's committed or discarded.
- Homebrew's completions are on `fpath` before Ubuntu's `/etc/zsh/zshrc` runs its own `compinit`, which calls them insecure for `claude`, so `.zshenv` sets `skip_global_compinit=1`. Oh My Zsh runs `compinit` anyway.
- Every zsh, scripts included, runs `brew shellenv` once, about 10ms. A shell started from another one skips it, since `$HOMEBREW_PREFIX` is inherited.
- systemd services don't start a shell, so they still don't get Homebrew on PATH. Their units set their own environment.
