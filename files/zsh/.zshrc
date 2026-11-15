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
# in ~/.zprofile, or from brew on PATH. Without Homebrew it stays empty and nvm is skipped.
# Run before Oh My Zsh, so Homebrew's completions are on fpath when it runs compinit.
if [[ -z $HOMEBREW_PREFIX ]] && (( $+commands[brew] )); then
  eval "$(brew shellenv zsh)"
fi

source $ZSH/oh-my-zsh.sh

# nvm from Homebrew. Its completion script is bash-style and calls bashcompinit
# under zsh, so it is loaded after Oh My Zsh has run compinit.
if [[ -n $HOMEBREW_PREFIX && -s $HOMEBREW_PREFIX/opt/nvm/nvm.sh ]]; then
  export NVM_DIR="$HOME/.nvm"
  \. "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"
  [ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ] && \. "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"
fi

# Re-dump the Brewfile whenever brew changes what's installed, so the change shows up in git.
# npm globals are left out: they belong to whichever Node nvm has active.
# This file is at files/zsh/.zshrc in the clone, with ~/.zshrc linked to it.
DOTFILES_BREWFILE=${${(%):-%x}:A:h:h:h}/homebrew/Brewfile
brew() {
  command brew "$@" || return
  case $1 in
    install|uninstall|remove|rm|reinstall|tap|untap)
      command brew bundle dump --file="$DOTFILES_BREWFILE" --force --no-npm >/dev/null
      ;;
  esac
}

# Vite+ bin (https://viteplus.dev). Its env script registers completions with compdef,
# so it is loaded after Oh My Zsh has run compinit. Skipped where Vite+ isn't installed.
[ -s "$HOME/.config/vite-plus/env" ] && . "$HOME/.config/vite-plus/env"
