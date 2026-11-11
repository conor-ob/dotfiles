# Config is symlinked from a clone on every machine

Agreed 2026-11-11.

On every machine and for every user, the role clones this repo to `~/github/conor-ob/dotfiles` and symlinks each config file into that clone: `~/.zshrc`, `~/.gitconfig`, `~/.claude/settings.json`, `~/.claude/CLAUDE.md` and, on the Mac, Ghostty's config. A change made on any machine, by hand or by a tool, shows up in `git status` there.

This replaces the one-line stub files (`source ...`, `[include]`, `@...`) that pointed each tool at this repo.

## Considered options

- **Keep the stub files.** Rejected: `settings.json` can't include another file the way `CLAUDE.md` does with `@`, so it would need a symlink anyway. One mechanism for every file is simpler.
- **Copy files to the server from the Mac.** Ansible runs from the Mac, so copying is the default. Rejected: a change made on the server would be invisible and lost on the next run.

## Consequences

- `~/.claude/settings.json` is shared, so permissions, the model and enabled plugins are the same everywhere. The `autoMode.environment` block Claude Code generated is removed first: it describes one Mac repo and doesn't belong on other machines.
- When a tool changes a config file on the server, for example Claude Code enabling a plugin, the server's clone has a change to commit. The `claude` user can open a PR for it.
- To check during implementation: Claude Code must write `settings.json` through the symlink rather than replacing the link with a plain file. If it doesn't, this decision needs revisiting.
