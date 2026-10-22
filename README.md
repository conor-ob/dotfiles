# dotfiles

Shell, terminal, git, Homebrew and Claude Code config for macOS: zsh on Oh My Zsh and Ghostty, both in Dracula.

## Layout

| Path | Role |
|---|---|
| `zsh/.zshrc` | Oh My Zsh with the `dracula` theme and the `git`, `zsh-autosuggestions`, `you-should-use` and `zsh-syntax-highlighting` plugins, plus `zsh-completions` on `fpath`, Homebrew's `nvm`, and a `brew` wrapper that keeps `homebrew/Brewfile` in sync |
| `ghostty/config` | Ghostty: bundled `Dracula` theme over a `#0b2a35` background, Monaco 16 with `font-thicken` |
| `git/.gitconfig` | Global git config: identity, `main` as the default branch, `push.autoSetupRemote`, rebase-on-pull with autostash, fetch pruning, `zdiff3` conflicts, `histogram` diffs, `rerere`, and `excludesfile` pointing at `git/.gitignore_global` |
| `git/.gitignore_global` | Global ignores: editor backups, `.DS_Store`, `.claude/settings.local.json`, `.claude/worktrees/` |
| `homebrew/Brewfile` | Installed Homebrew formulae and casks, plus VS Code extensions, from `brew bundle dump` |
| `claude/CLAUDE.md` | Global Claude Code instructions (git conventions) |
| `docs/agents` | Config for the agent skills: issue tracker, triage labels, domain docs |

## Setup

Clone to `~/github/conor-ob/dotfiles`. The files aren't symlinked; a one-line stub in each tool's own config points at this repo, so edits here take effect without copying anything:

```sh
echo 'source $HOME/github/conor-ob/dotfiles/zsh/.zshrc' > ~/.zshrc
echo 'config-file="~/github/conor-ob/dotfiles/ghostty/config"' > ~/Library/Application\ Support/com.mitchellh.ghostty/config
printf '[include]\n\tpath = ~/github/conor-ob/dotfiles/git/.gitconfig\n' > ~/.gitconfig
echo '@~/github/conor-ob/dotfiles/claude/CLAUDE.md' > ~/.claude/CLAUDE.md
```

The `.zshrc` expects [Oh My Zsh](https://ohmyz.sh) at `~/.oh-my-zsh`, with these cloned into `$ZSH_CUSTOM`:

- `themes/dracula`: [dracula/zsh](https://github.com/dracula/zsh)
- `plugins/zsh-syntax-highlighting`: [zsh-users/zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- `plugins/zsh-autosuggestions`: [zsh-users/zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- `plugins/zsh-completions`: [zsh-users/zsh-completions](https://github.com/zsh-users/zsh-completions)
- `plugins/you-should-use`: [MichaelAquilina/zsh-you-should-use](https://github.com/MichaelAquilina/zsh-you-should-use)

[nvm](https://github.com/nvm-sh/nvm) comes from Homebrew (`brew install nvm`) and keeps its Node versions in `~/.nvm`.

Install everything in the Brewfile with:

```sh
brew bundle install --file=~/github/conor-ob/dotfiles/homebrew/Brewfile
```

After any `brew install`, `uninstall`, `reinstall`, `tap` or `untap`, the `brew` wrapper in `.zshrc` re-dumps the Brewfile, so the change shows up in `git status` for you to commit or discard. VS Code extensions installed outside `brew` aren't picked up until the next dump. Global npm packages are left out, since they belong to whichever Node version nvm has active.

Reload Ghostty with Cmd+Shift+, and zsh with `exec zsh`.
