# Claude Code comes from the cask and apt stable channels

Agreed 2026-11-11.

Claude Code is installed through each machine's package manager, on the stable channel. On the Mac it's the `claude-code` cask in `Brewfile.mac` (not `claude-code@latest`). On the server it's the `claude-code` package from Anthropic's apt `stable` repository, installed once for both users. Both are updated by our own update runs (`brew upgrade` on the Mac, the server's update runs), not by Claude Code updating itself.

## Considered options

- **The native installer** (`curl -fsSL https://claude.ai/install.sh | bash`) on both machines. It installs per user with no sudo and updates itself in the background. Rejected: the install should be declared in code and updated on purpose. It would also mean two copies on the server, one per user.

## Consequences

- Neither channel pins a version. What's in code is "install `claude-code` from the stable channel"; the version is whatever that channel had at the last update.
- The apt install needs sudo, so it's a `become` task in the role (ADR-0002). The playbook connects as the admin user, which has it.
- Claude Code's own auto-updater isn't the update path on either machine.
