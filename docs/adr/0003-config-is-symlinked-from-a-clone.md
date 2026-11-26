# Config is symlinked from a clone on every machine

Agreed 2026-11-11.

On every machine and for every user, the role clones this repo to `~/github/conor-ob/dotfiles` and symlinks each config file into that clone: `~/.zshrc`, `~/.gitconfig`, `~/.claude/settings.json`, `~/.claude/CLAUDE.md` and, on the Mac, Ghostty's config. A change made on any machine, by hand or by a tool, shows up in `git status` there.

This replaces the one-line stub files (`source ...`, `[include]`, `@...`) that pointed each tool at this repo.

## Keeping clones current

A clone is only updated by running the role: `ansible-playbook dotfiles.yaml` on the Mac, or the server's playbook from the Mac. Each run fast-forwards the clone and then installs anything new, so config files and packages always change together, and `--check --diff` shows both first. After merging a change here, run the server's playbook to apply it there.

The role never overwrites local work. If a clone has uncommitted changes or isn't on `main`, the role leaves it alone and prints a warning. Otherwise it fast-forwards `main`. The rule is the same on the Mac, where a clone is often mid-edit on a branch.

## Considered options

- **Keep the stub files.** Rejected: `settings.json` can't include another file the way `CLAUDE.md` does with `@`, so it would need a symlink anyway. One mechanism for every file is simpler.
- **Copy files to the server from the Mac.** Ansible runs from the Mac, so copying is the default. Rejected: a change made on the server would be invisible and lost on the next run.
- **A nightly timer on the server that pulls each clone.** Rejected: config files would update on their own while new packages waited for a playbook run, leaving the server half up to date.

## Consequences

- `~/.claude/settings.json` is shared, so permissions, the model and enabled plugins are the same everywhere. The `autoMode.environment` block Claude Code generated is removed first: it describes one Mac repo and doesn't belong on other machines.
- When a tool changes a config file on the server, for example Claude Code enabling a plugin, the server's clone has a change to commit. The `claude` user can open a PR for it. Until it's committed, the role's warning flags that clone on every run.
- git's global ignore file is linked too, at `~/.config/git/ignore` (git's default location), instead of a `core.excludesfile` path in `.gitconfig`, so it works wherever the clone lives. It relies on `$XDG_CONFIG_HOME` staying unset.
- Claude Code must write `settings.json` through the symlink rather than replacing the link with a plain file. Checked on 2026-11-16 with Claude Code 2.1.311: disabling and enabling a plugin wrote through the link, which stayed a symlink.
