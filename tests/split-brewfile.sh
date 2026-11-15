#!/usr/bin/env bash
# Runs files/homebrew/split-brewfile against each case in tests/split-brewfile. A case is a fresh dump,
# the Brewfiles in the folder before the split (before/, may be empty) and the Brewfiles expected after it
# (after/). Splitting the same dump again must change nothing.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
split=$here/../files/homebrew/split-brewfile
failed=0

# Splits the case's dump into the folder and compares the result with the case's after/.
split_matches() {
  "$split" "$2" <"$1/dump" && diff -ru -x .keep "$1/after" "$2"
}

for case in "$here"/split-brewfile/*/; do
  name=$(basename "$case")
  dir=$(mktemp -d)
  cp -R "$case/before/." "$dir"
  if ! split_matches "$case" "$dir"; then
    echo "FAIL: $name"
    failed=1
  elif ! split_matches "$case" "$dir"; then
    echo "FAIL: $name (splitting the same dump again changed the Brewfiles)"
    failed=1
  else
    echo "ok: $name"
  fi
  rm -rf "$dir"
done

exit "$failed"
