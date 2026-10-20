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

source $ZSH/oh-my-zsh.sh

# Re-dump the Brewfile whenever brew changes what's installed, so the change shows up in git.
DOTFILES_BREWFILE=${${(%):-%x}:A:h:h}/homebrew/Brewfile
brew() {
  command brew "$@" || return
  case $1 in
    install|uninstall|remove|rm|reinstall|tap|untap)
      command brew bundle dump --file="$DOTFILES_BREWFILE" --force >/dev/null
      ;;
  esac
}
