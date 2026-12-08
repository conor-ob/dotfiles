# mise manages Node versions

Agreed 2026-12-08. Replaces `nvm` in ADR-0004.

`mise` from the shared `Brewfile` switches Node versions on every machine, in place of `nvm`. `.zshrc` activates it, and the role links `~/.config/mise/config.toml` into the clone. That config turns on `.nvmrc` and `.node-version` for Node, which mise ignores by default, and leaves `package.json` off, so mise picks the same version nvm did.

The config sets no global Node. Outside a repo that pins one, Homebrew's `node` stays on `PATH`. It's installed anyway, since `vite-plus` depends on it.

## Considered options

- **Keep nvm.** Rejected: sourcing `nvm.sh` slows every new shell, and it only covers Node.
- **A `mise.toml` in each repo.** Rejected: every repo already pins Node in `.nvmrc`, which CI's `actions/setup-node` reads too.

## Consequences

- Each user's Node versions live in mise's data folder under their home, not `~/.nvm`. Versions installed with nvm aren't carried over: `mise install` in a repo installs the version it pins.
- Global npm packages belong to each mise-installed Node, as they did with nvm, so they need installing again once.
- A repo can pin other tools, such as Python or `check-jsonschema`, in its own `mise.toml`, instead of installing them for the whole machine with `brew install`.
