# Every machine gets the same user setup

Agreed 2026-11-11.

The Mac and the server get the same user setup: the same Homebrew packages, the same zsh with Oh My Zsh, the Dracula theme and all its plugins, the same git config and the same Claude Code config and plugins. Only things that can't exist on Linux are Mac-only: casks, Mac App Store apps, VS Code extensions, Ghostty and Karabiner. Anything else that differs needs a written reason in an ADR.

On the server, the admin user and the `claude` user get identical user setups, including the same git identity (`conor-ob`). Working on the server, through T3 Code, Remote Control or SSH, should feel the same as working on the Mac.

## Considered options

- **A separate git identity for the `claude` user**, so its commits are easy to spot. Rejected: it signs in to GitHub as the owner anyway, its PRs already show which branch they came from, and it would be the first difference between the two users.
- **A lighter shell on the server** (plain zsh or bash). Rejected: Oh My Zsh costs nothing on a server, and a different shell breaks the rule above.

## Consequences

- This repo is no longer macOS-only. Every file must work on Linux, or be listed as Mac-only.
- Homebrew lives in its default location on each platform: `/opt/homebrew` on the Mac (Apple silicon) and `/home/linuxbrew/.linuxbrew` on Linux, the only Linux location with bottles. The role uses those paths directly. The shell prefers what Homebrew itself reports (`$HOMEBREW_PREFIX` from `brew shellenv`, or `brew` on `PATH`) and falls back to them. Intel Macs, where Homebrew lives in `/usr/local`, are out of scope. (Amended 2026-12-07: this said Homebrew's location was never hardcoded, but the role always used the default paths.)
- Logins can't be shared through git. The Claude Code subscription login (`claude auth login`) and `gh auth login` are a one-time manual step for each user on each machine.
