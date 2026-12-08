# The Brewfile splits into shared and Mac-only

Agreed 2026-11-11.

`homebrew/Brewfile` splits into two files. The shared `Brewfile` holds cross-platform `brew` formulae and is installed on every machine. `Brewfile.mac` holds casks, Mac App Store apps, VS Code extensions and any formula that only works on macOS, and is installed on the Mac only.

The `brew` wrapper keeps re-dumping after `brew install`, `uninstall` and the like, but only on the Mac, where new tools are tried first. It sorts each entry into the right file: casks, `mas` and VS Code entries go to `Brewfile.mac`, a formula already listed there stays there, and every other formula goes to the shared `Brewfile`. On the server the wrapper is off, and Homebrew packages come only from the shared `Brewfile`, applied by the role.

## Node and pnpm

`node`, `mise` and `pnpm` come from the shared `Brewfile` on every machine. `mise` replaced `nvm` in ADR-0009.

- **Corepack isn't used.** pnpm already switches to the version a repo pins in its `packageManager` field (`manage-package-manager-versions`, on by default since pnpm 10), which is what Corepack would add. Node is also dropping Corepack from its own releases.
- `node` stays even alongside `mise`, because other formulae (e.g. `vite-plus`) depend on it.

## Consequences

- Ansible and the 1Password CLI (`ansible`, `cask "1password-cli"`) go in `Brewfile.mac`. Only the Mac runs playbooks and renders secrets.
- A tool reaches the server through a change to the shared `Brewfile` and the next playbook run, never by installing it on the server by hand.
