# The admin user owns Homebrew on the server

Agreed 2026-11-11.

Homebrew on Linux has one shared location, `/home/linuxbrew/.linuxbrew`, with one owner. On the server the admin user owns it. The `claude` user can run everything installed there but can't install, upgrade or remove anything.

## Considered options

- **Give the `claude` user write access too.** Rejected: it could replace a program the admin user runs, such as `git`, with its own version. That would break the fence that keeps Claude sessions away from sudo.
- **A separate Homebrew for each user.** Rejected: Homebrew only supports its default location on Linux. Anywhere else, packages build from source.

## Consequences

- The role installs and upgrades Homebrew packages as the admin user, even when it is setting up the `claude` user.
- If a Claude session on the server needs a new tool, it goes through a PR to the shared `Brewfile` (ADR-0004).
