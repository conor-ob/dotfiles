export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="dracula"

# zsh-syntax-highlighting must be the last plugin loaded
plugins=(
 git
 zsh-autosuggestions
 you-should-use
 zsh-syntax-highlighting
)

# zsh-completions is added to fpath rather than loaded as a plugin, per its README.
# Oh My Zsh runs compinit itself, so it must not be called here as well.
fpath+=${ZSH_CUSTOM:-$ZSH/custom}/plugins/zsh-completions/src

# Homebrew's prefix differs between macOS and Linux, so it comes from Homebrew itself: from brew shellenv
# in ~/.zprofile, or from brew on PATH or in Homebrew's default locations, where a user who doesn't own
# Homebrew finds it. Without Homebrew it stays empty and mise is skipped.
# Run before Oh My Zsh, so Homebrew's completions are on fpath when it runs compinit.
if [[ -z $HOMEBREW_PREFIX ]]; then
  for brew_bin in $commands[brew] /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [[ -x $brew_bin ]] && eval "$($brew_bin shellenv zsh)" && break
  done
  unset brew_bin
fi

# Oh My Zsh only trusts completions in folders owned by root or the current user. A user who can run
# Homebrew but doesn't own it, such as claude on the server, would get a warning in every shell and no
# Homebrew completions. It already runs the owner's Homebrew programs, so it trusts their completions too
# (ADR-0005). The Homebrew owner keeps the check.
[[ -n $HOMEBREW_PREFIX && ! -O $HOMEBREW_PREFIX ]] && ZSH_DISABLE_COMPFIX=true

source $ZSH/oh-my-zsh.sh

# mise from Homebrew, as shims: each run of node picks the version pinned in .nvmrc wherever it runs,
# using ~/.config/mise/config.toml, and falls back to Homebrew's node where nothing is pinned (ADR-0009).
# Not full activation: Claude Code keeps the PATH from one shell for the whole session, so the version
# of whichever repo it started in would follow it into every other repo.
if [[ -n $HOMEBREW_PREFIX && -x $HOMEBREW_PREFIX/bin/mise ]]; then
  eval "$($HOMEBREW_PREFIX/bin/mise activate zsh --shims)"
fi

# On the Mac, re-dump the Brewfiles whenever brew changes what's installed, so the change shows up
# in git. split-brewfile sorts the dump into the shared Brewfile and Brewfile.mac (ADR-0004).
# npm globals are left out: they belong to whichever Node mise has active. Elsewhere brew is left
# alone, so Homebrew only ever matches the Brewfile in git.
# This file is at files/zsh/.zshrc in the clone, with ~/.zshrc linked to it.
if [[ $OSTYPE == darwin* ]]; then
  DOTFILES_HOMEBREW=${${(%):-%x}:A:h:h}/homebrew
  brew() {
    command brew "$@" || return
    case $1 in
      install|uninstall|remove|rm|reinstall|tap|untap)
        # Dumped first, so a failed or empty dump never empties the Brewfiles.
        local dump
        dump=$(command brew bundle dump --file=- --no-npm) && [[ -n $dump ]] &&
          print -r -- "$dump" | "$DOTFILES_HOMEBREW/split-brewfile" "$DOTFILES_HOMEBREW"
        ;;
    esac
  }
fi

# Vite+ bin (https://viteplus.dev). Its env script registers completions with compdef,
# so it is loaded after Oh My Zsh has run compinit. Skipped where Vite+ isn't installed.
[ -s "$HOME/.config/vite-plus/env" ] && . "$HOME/.config/vite-plus/env"
