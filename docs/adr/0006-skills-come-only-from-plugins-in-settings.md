# Skills come only from plugins listed in settings

Agreed 2026-11-11.

Every Claude Code skill comes from a plugin listed in the shared `files/claude/settings.json`, under `enabledPlugins`, with every marketplace they come from under `extraKnownMarketplaces`. That includes the default `claude-plugins-official`: Claude Code writes any marketplace it adds into settings, so listing them all means adding one leaves the clone clean. The role also runs `claude plugin install` for each listed plugin, in case Claude Code doesn't install them on its own from settings. Enabling a plugin on any machine changes the shared settings, so every machine ends up with the same skills.

## Considered options

- **Skills installed with `npx skills`** into `~/.agents/skills`, as `teach` was in June 2026. Rejected: a second list outside git, and `teach` now ships in the `mattpocock-skills` plugin anyway. The leftover `~/.agents` install is removed.
- **Personal skills kept in this repo** and symlinked into `~/.claude/skills/`. Not needed yet, since every skill in use comes from a plugin. Revisit if a skill of your own is written.

## Consequences

- Skills synced from the claude.ai account follow the login, not the machine, so they need nothing from this repo.
