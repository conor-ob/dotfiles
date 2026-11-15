#!/usr/bin/env bash
# Runs files/homebrew/split-brewfile against each case in tests/split-brewfile. A case is a fresh dump,
# the Brewfiles in the folder before the split (before/, may be empty) and the Brewfiles expected after it
# (after/). Splitting the expected Brewfiles' own dump again must change nothing.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
split=$here/../files/homebrew/split-brewfile
failed=0

for case in "$here"/split-brewfile/*/; do
  name=$(basename "$case")
  dir=$(mktemp -d)
  cp -R "$case/before/." "$dir"
  if ! "$split" "$dir" <"$case/dump" || ! diff -ru -x .keep "$case/after" "$dir"; then
    echo "FAIL: $name"
    failed=1
  elif ! "$split" "$dir" <"$case/dump" || ! diff -ru -x .keep "$case/after" "$dir"; then
    echo "FAIL: $name (splitting the same dump again changed the Brewfiles)"
    failed=1
  else
    echo "ok: $name"
  fi
  rm -rf "$dir"
done

exit "$failed"
