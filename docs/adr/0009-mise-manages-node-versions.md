# mise manages Node versions

Agreed 2026-12-08. Replaces `nvm` in ADR-0004.

`mise` from the shared `Brewfile` switches Node versions on every machine, in place of `nvm`. `.zshrc` puts its shims on `PATH`, and the role links `~/.config/mise/config.toml` into the clone. That config turns on `.nvmrc` and `.node-version` for Node, which mise ignores by default, and leaves `package.json` off, so mise picks the same version nvm did.

The main reason is Claude Code. It takes `PATH` and functions from one shell when a session starts, but not zsh's hooks, so nothing switches Node as it moves between repos. nvm gave it whatever version was the default, whatever `.nvmrc` said. Shims choose the version each time `node` runs, from the folder it runs in, so a frozen `PATH` still works.

The config sets no global Node. Outside a repo that pins one, Homebrew's `node` stays on `PATH`. It's installed anyway, since `vite-plus` depends on it.

## Considered options

- **Keep nvm.** Rejected: Claude Code never runs `nvm use`, sourcing `nvm.sh` slows every new shell, and it only covers Node.
- **Full `mise activate` in `.zshrc`.** Rejected: it puts the current repo's Node in front of the shims, so Claude Code would keep the version of whichever repo its session started in. Shims cost a few milliseconds a run, and `which node` shows the shim.
- **A `mise.toml` in each repo.** Rejected: every repo already pins Node in `.nvmrc`, which CI's `actions/setup-node` reads too.

## Consequences

- Each user's Node versions live in mise's data folder under their home, not `~/.nvm`. Versions installed with nvm aren't carried over: `mise install` in a repo installs the version it pins. mise only makes a shim once it has installed some Node, so the role installs Node's LTS with mise for each user if the `node` shim is missing. After that, running `node` in a repo whose version is missing installs it.
- Global npm packages belong to each mise-installed Node, as they did with nvm, so they need installing again once.
- A repo can pin other tools, such as Python or `check-jsonschema`, in its own `mise.toml`, instead of installing them for the whole machine with `brew install`.
