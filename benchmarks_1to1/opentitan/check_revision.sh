# Sourced before building the primary or sideload tests.
expected=269ce1b32e36d617ccc62d9e7a71494f6f8fb52b
if [ "$(cd "$OT_DIR" && git rev-parse HEAD)" != "$expected" ]; then
  echo "Expected OpenTitan $expected" >&2
  exit 1
fi
(cd "$OT_DIR" && git diff --quiet HEAD -- hw)
