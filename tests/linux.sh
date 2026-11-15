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

# What the Mac has today: admin gets the old stub, claude gets a config of its own to keep as a backup.
printf '[include]\n\tpath = ~/github/conor-ob/dotfiles/git/.gitconfig\n' >/home/admin/.gitconfig
printf '[user]\n\tname = someone-else\n' >/home/claude/.gitconfig
chown admin: /home/admin/.gitconfig
chown claude: /home/claude/.gitconfig

# The role clones from a copy of this checkout that both users can read, on a branch of its own,
# so it sets up the code under test rather than main.
mkdir /srv/dotfiles
tar -C "$src" --exclude=.git -cf - . | tar -C /srv/dotfiles --no-same-owner -xf -
git -C /srv/dotfiles init -q -b ci
git -C /srv/dotfiles add -A
git -C /srv/dotfiles -c user.name=ci -c user.email=ci@localhost commit -q -m ci
chmod -R a+rX /srv/dotfiles
git config --system --add safe.directory /srv/dotfiles

play() {
  local playbook=$1 user=$2
  shift 2
  (cd /srv/dotfiles && sudo -u admin -H ansible-playbook "$playbook" "$@" \
    -e dotfiles_user="$user" -e dotfiles_homebrew_owner=admin \
    -e dotfiles_repo=/srv/dotfiles -e dotfiles_branch=ci)
}

echo "::group::Dry run for admin"
play dotfiles.yml admin --check --diff
echo "::endgroup::"

for user in "${users[@]}"; do
  echo "::group::First run for $user"
  play dotfiles.yml "$user"
  echo "::endgroup::"
done

for user in "${users[@]}"; do
  echo "::group::Second run for $user"
  play dotfiles.yml "$user" | tee /tmp/second-run.log
  echo "::endgroup::"
  if grep -Eq 'changed=[1-9]' /tmp/second-run.log; then
    echo "::error::The second run for $user changed something"
    exit 1
  fi
done

for user in "${users[@]}"; do
  echo "::group::Checks for $user"
  play tests/checks.yml "$user"
  echo "::endgroup::"
done

if ! compgen -G '/home/claude/.gitconfig.backup-*' >/dev/null; then
  echo "::error::claude's own ~/.gitconfig wasn't kept as a backup"
  exit 1
fi
