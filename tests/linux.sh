#!/usr/bin/env bash
# Runs the role in a fresh Ubuntu container as the server would: an admin user with sudo runs it
# for itself and for the claude user, twice, then the checks playbook runs for both.
set -euo pipefail

src=$(cd "$(dirname "$0")/.." && pwd)
users=(admin claude)

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
# python3-apt comes with Ubuntu Server but not the container image, and apt's check mode needs it.
apt-get install -y -qq ansible-core git python3-apt sudo >/dev/null

useradd --create-home --shell /bin/bash admin
echo 'admin ALL=(ALL) NOPASSWD:ALL' >/etc/sudoers.d/admin
useradd --create-home --shell /bin/bash claude

# What the Mac has today: admin gets the old stubs, claude gets a config of its own to keep as a backup.
printf '[include]\n\tpath = ~/github/conor-ob/dotfiles/git/.gitconfig\n' >/home/admin/.gitconfig
printf 'source $HOME/github/conor-ob/dotfiles/zsh/.zshrc\n' >/home/admin/.zshrc
mkdir /home/admin/.claude /home/claude/.claude
printf '@~/github/conor-ob/dotfiles/claude/CLAUDE.md\n' >/home/admin/.claude/CLAUDE.md
printf '[user]\n\tname = someone-else\n' >/home/claude/.gitconfig
printf '{"model": "sonnet"}\n' >/home/claude/.claude/settings.json
chown -R admin: /home/admin/.gitconfig /home/admin/.zshrc /home/admin/.claude
chown -R claude: /home/claude/.gitconfig /home/claude/.claude

# The role clones from a copy of this checkout that both users can read, on a branch of its own,
# so it sets up the code under test rather than main.
mkdir /srv/dotfiles
tar -C "$src" --exclude=.git -cf - . | tar -C /srv/dotfiles --no-same-owner -xf -
git -C /srv/dotfiles init -q -b ci
git -C /srv/dotfiles add -A
git -C /srv/dotfiles -c user.name=ci -c user.email=ci@localhost commit -q -m ci
chmod -R a+rX /srv/dotfiles
git config --system --add safe.directory /srv/dotfiles

# The role installs from the Brewfiles in this copy. Linux must never read Brewfile.mac (ADR-0004), so
# here it fails whatever evaluates it. Only the working tree changes, so the clones get the real one.
echo 'raise "Brewfile.mac was read on Linux"' >/srv/dotfiles/files/homebrew/Brewfile.mac

play() {
  local playbook=$1 user=$2
  shift 2
  (cd /srv/dotfiles && sudo -u admin -H ansible-playbook "$playbook" "$@" \
    -e dotfiles_user="$user" -e dotfiles_homebrew_owner=admin \
    -e dotfiles_repo=/srv/dotfiles -e dotfiles_branch=ci)
}

# A user name is never run as shell, so one that doesn't exist fails clearly and runs nothing.
echo "::group::A user that doesn't exist fails the run"
if play dotfiles.yaml '$(touch${IFS}/tmp/injected)' --check | tee /tmp/no-user.log; then
  echo "::error::The run for a user that doesn't exist passed"
  exit 1
fi
if [ -e /tmp/injected ]; then
  echo "::error::The user name was run as shell"
  exit 1
fi
if ! grep -Fq 'There is no user $(touch${IFS}/tmp/injected)' /tmp/no-user.log; then
  echo "::error::The run for a user that doesn't exist didn't say so"
  exit 1
fi
echo "::endgroup::"

echo "::group::Dry run for admin"
play dotfiles.yaml admin --check --diff
echo "::endgroup::"

for user in "${users[@]}"; do
  echo "::group::First run for $user"
  play dotfiles.yaml "$user"
  echo "::endgroup::"
done

for user in "${users[@]}"; do
  echo "::group::Second run for $user"
  play dotfiles.yaml "$user" | tee /tmp/second-run.log
  echo "::endgroup::"
  if grep -Eq 'changed=[1-9]' /tmp/second-run.log; then
    echo "::error::The second run for $user changed something"
    exit 1
  fi
  # Installing plugins must not rewrite the linked settings.json, or every new clone has local work.
  if [ -n "$(sudo -u "$user" git -C "/home/$user/github/conor-ob/dotfiles" status --porcelain)" ]; then
    echo "::error::The runs for $user left changes in its clone:"
    sudo -u "$user" git -C "/home/$user/github/conor-ob/dotfiles" diff
    exit 1
  fi
done

for user in "${users[@]}"; do
  echo "::group::Checks for $user"
  play tests/checks.yaml "$user"
  echo "::endgroup::"
done

for file in .gitconfig .claude/settings.json; do
  if ! compgen -G "/home/claude/$file.backup-*" >/dev/null; then
    echo "::error::claude's own ~/$file wasn't kept as a backup"
    exit 1
  fi
done
if compgen -G '/home/admin/.*.backup-*' >/dev/null || compgen -G '/home/admin/.claude/*.backup-*' >/dev/null; then
  echo "::error::admin's old stubs were backed up rather than replaced"
  exit 1
fi

# The rest moves the remote on and runs the role again, to check it never overwrites local work.
advance_remote() {
  date +%s%N >/srv/dotfiles/ci-marker
  git -C /srv/dotfiles add ci-marker
  git -C /srv/dotfiles -c user.name=ci -c user.email=ci@localhost commit -q -m "ci: $1"
  chmod -R a+rX /srv/dotfiles
}

clone=github/conor-ob/dotfiles  # under each user's home
clone_head() { sudo -u "$1" git -C "/home/$1/$clone" rev-parse HEAD; }

echo "::group::A clean clone on the branch is fast-forwarded"
advance_remote "move on"
before=$(clone_head admin)
play dotfiles.yaml admin --check --diff | tee /tmp/dry-run.log
if [ "$(clone_head admin)" != "$before" ] || ! grep -Eq 'changed=[1-9]' /tmp/dry-run.log; then
  echo "::error::A dry run didn't report the fast-forward, or made it"
  exit 1
fi
play dotfiles.yaml admin
if [ "$(clone_head admin)" != "$(git -C /srv/dotfiles rev-parse HEAD)" ]; then
  echo "::error::admin's clean clone wasn't fast-forwarded"
  exit 1
fi
play dotfiles.yaml admin | tee /tmp/after-fast-forward.log
if grep -Eq 'changed=[1-9]' /tmp/after-fast-forward.log; then
  echo "::error::The run after the fast-forward changed something"
  exit 1
fi
echo "::endgroup::"

# On the Mac, dotfiles.yaml runs the role from the clone itself, so the Brewfiles it installs are the clone's.
play_from_clone() {
  (cd "/home/admin/$clone" && sudo -u admin -H ansible-playbook dotfiles.yaml \
    -e dotfiles_repo=/srv/dotfiles -e dotfiles_branch=ci)
}
brew_has() { sudo -u admin -H /home/linuxbrew/.linuxbrew/bin/brew list --formula "$1" >/dev/null 2>&1; }

echo "::group::A run from the clone installs a formula the fast-forward added"
printf '# Program providing model for GNU coding standards and practices\nbrew "hello"\n' >>/srv/dotfiles/files/homebrew/Brewfile
git -C /srv/dotfiles add files/homebrew/Brewfile
git -C /srv/dotfiles -c user.name=ci -c user.email=ci@localhost commit -q -m "ci: add hello to the Brewfile"
chmod -R a+rX /srv/dotfiles
if brew_has hello; then
  echo "::error::hello was installed before the Brewfile asked for it"
  exit 1
fi
play_from_clone
if [ "$(clone_head admin)" != "$(git -C /srv/dotfiles rev-parse HEAD)" ] || ! brew_has hello; then
  echo "::error::The run from admin's clone didn't fast-forward it and install hello in the same run"
  exit 1
fi
play_from_clone | tee /tmp/after-brewfile.log
if grep -Eq 'changed=[1-9]' /tmp/after-brewfile.log; then
  echo "::error::The run after installing hello changed something"
  exit 1
fi
echo "::endgroup::"

# Runs the role for a user whose clone has local work, and checks it was left alone with a warning.
expect_untouched() {
  local user=$1 reason=$2 before
  before=$(clone_head "$user")
  advance_remote "move on past $user"
  play dotfiles.yaml "$user" | tee /tmp/untouched.log
  if [ "$(clone_head "$user")" != "$before" ]; then
    echo "::error::$user's clone was moved although $reason"
    exit 1
  fi
  if ! grep -Fq "left /home/$user/$clone alone because $reason" /tmp/untouched.log; then
    echo "::error::The run for $user didn't warn that its clone was left alone because $reason"
    exit 1
  fi
  if grep -Eq 'changed=[1-9]' /tmp/untouched.log; then
    echo "::error::The run for $user changed something although its clone was left alone"
    exit 1
  fi
}

echo "::group::A clone with uncommitted changes is left alone"
echo '# local edit' | sudo -u claude tee -a "/home/claude/$clone/files/git/.gitconfig" >/dev/null
expect_untouched claude "it has uncommitted changes"
if ! sudo -u claude grep -Fxq '# local edit' "/home/claude/$clone/files/git/.gitconfig"; then
  echo "::error::claude's uncommitted change was lost"
  exit 1
fi
echo "::endgroup::"

echo "::group::A clone on another branch is left alone"
sudo -u admin git -C "/home/admin/$clone" switch -q -c feat/local-work
expect_untouched admin "it's on feat/local-work, not ci"
echo "::endgroup::"

# admin's clone is still on feat/local-work from the group above.
echo "::group::A clone left alone still installs its own Brewfiles"
printf '# Banner-like program prints strings as ASCII art\nbrew "figlet"\n' \
  | sudo -u admin tee -a "/home/admin/$clone/files/homebrew/Brewfile" >/dev/null
sudo -u admin git -C "/home/admin/$clone" commit -q -am "local work: add figlet"
play_from_clone | tee /tmp/local-brewfile.log
if ! grep -Fq "left /home/admin/$clone alone because it's on feat/local-work, not ci" /tmp/local-brewfile.log; then
  echo "::error::The run from admin's clone didn't warn that it was left alone"
  exit 1
fi
if ! brew_has figlet; then
  echo "::error::The run from admin's clone didn't install the formula its own Brewfile added"
  exit 1
fi
echo "::endgroup::"

echo "::group::A clone with commits that aren't on the remote is left alone"
sudo -u claude git -C "/home/claude/$clone" commit -q -am "local work"
expect_untouched claude "it has commits that aren't on origin/ci"
echo "::endgroup::"

# claude's clone still has the unpushed commit from the group above, so it's left alone and can't get
# a file the remote adds. A newer role that links that file must skip the link rather than fail.
echo "::group::A clone left alone that lacks a newly linked file skips that link with a warning"
mkdir /srv/dotfiles/files/ci
echo '# linked by ci' >/srv/dotfiles/files/ci/linked
sed -i '/^dotfiles_links:$/a\  - dest: .ci-linked\n    src: files/ci/linked' /srv/dotfiles/vars/main.yaml
git -C /srv/dotfiles add files/ci/linked vars/main.yaml
git -C /srv/dotfiles -c user.name=ci -c user.email=ci@localhost commit -q -m "ci: link a new file"
chmod -R a+rX /srv/dotfiles
expect_untouched claude "it has commits that aren't on origin/ci"
if ! grep -Fq "didn't link ~/.ci-linked because /home/claude/$clone has no files/ci/linked" /tmp/untouched.log; then
  echo "::error::The run for claude didn't warn that it skipped ~/.ci-linked"
  exit 1
fi
if [ -e /home/claude/.ci-linked ] || [ -L /home/claude/.ci-linked ]; then
  echo "::error::claude got a ~/.ci-linked although its clone has no files/ci/linked"
  exit 1
fi
play tests/checks.yaml claude
echo "::endgroup::"
