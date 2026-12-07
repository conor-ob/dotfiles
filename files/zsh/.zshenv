# zsh reads this file in every shell: login or not, interactive or not, so `sudo -iu <user> <cmd>` and
# `ssh <machine> <cmd>` find Homebrew's tools too (ADR-0009). Keep it quiet and quick.
# This file is at files/zsh/.zshenv in the clone, with ~/.zshenv linked to it.

# Keep the first copy of anything added to PATH or fpath twice, such as by brew shellenv in the Mac's
# own ~/.zprofile, which runs after this file in a login shell.
typeset -U path PATH fpath FPATH

# Ubuntu's /etc/zsh/zshrc runs a plain compinit unless this is set. Oh My Zsh runs its own, which knows
# a user who doesn't own Homebrew trusts its completions (ADR-0005). Ubuntu's would find Homebrew's
# completions on fpath from below, call them insecure for the claude user, and abort with an error.
skip_global_compinit=1

# Homebrew's prefix differs between macOS and Linux, so it comes from Homebrew itself: from brew on PATH
# or in Homebrew's default locations, where a user who doesn't own Homebrew finds it too. Skipped when a
# parent shell already set it up. Without Homebrew it stays empty, and .zshrc skips what needs it.
if [[ -z $HOMEBREW_PREFIX ]]; then
  for brew_bin in $commands[brew] /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [[ -x $brew_bin ]] && eval "$($brew_bin shellenv zsh)" && break
  done
  unset brew_bin
fi

# Vite+ bin (https://viteplus.dev), which its installer adds here. .zshrc loads it again for its
# completions. Skipped where Vite+ isn't installed.
[ -s "$HOME/.config/vite-plus/env" ] && . "$HOME/.config/vite-plus/env"
