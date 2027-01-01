#!/usr/bin/env bash
# Check the source tree without changing the user's checkout.
set -eu
cd "$1"
expected=7263188db616b0a78ac786a775e355bcf507f3ec
actual=$(git rev-parse HEAD)
if [ "$actual" != "$expected" ] || ! git diff --quiet HEAD -- rtl vendor; then
  echo "Expected clean CHERIoT RTL and vendor files at $expected, found $actual. See result.md." >&2
  exit 1
fi
echo "CHERIoT RTL $actual"
