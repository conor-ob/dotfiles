# Brewfiles are piped from the role's copy

Agreed 2026-12-07.

The role installs the Brewfiles in its own copy of this repo, the one Ansible runs it from. It reads each one where Ansible runs and pipes it to `brew bundle check --file=-` and `brew bundle install --file=-` on the machine being set up. No task passes `brew` a path to a Brewfile.

On the Mac, Ansible runs on the machine it sets up, from the clone, so this is the clone's Brewfile, as before. The server is set up from the Mac, where the role is the copy `ansible-galaxy` installed. Its path doesn't exist on the server, so `brew bundle check` failed there and the install was always skipped, and Homebrew on the server had no formulae at all.

## Considered options

- **The Homebrew owner's clone.** It's on the machine, and the owner can read it, unlike `claude`'s clone on the server. Rejected: it's only there once the role has run for the owner, and a run from a worktree on the Mac would install the main clone's Brewfile instead of the one being tested.
- **Copy the Brewfile to the machine first.** Rejected: it adds a file to keep somewhere the owner can read, and a dry run can't copy it, so it would check against a missing or old copy.

## Consequences

- The server gets the Brewfile of the role `ansible-galaxy` last installed on the Mac, so install the role with `--force` before each server run, as the homelab README does.
- A Brewfile missing from the role's copy fails the run where Ansible reads it, instead of a `brew bundle check` failure that `failed_when: false` hid.
- A dry run still reports the install, since `removes:` now points at `brew`, which is always there once the Brewfiles are installed.
