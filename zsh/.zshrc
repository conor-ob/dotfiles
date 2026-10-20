export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="dracula"

# zsh-syntax-highlighting must be the last plugin loaded
plugins=(
 git
 zsh-autosuggestions
 you-should-use
 zsh-syntax-highlighting
)

# zsh-completions is added to fpath rather than loaded as a plugin, per its README
fpath+=${ZSH_CUSTOM:-$ZSH/custom}/plugins/zsh-completions/src
autoload -U compinit && compinit

source $ZSH/oh-my-zsh.sh
