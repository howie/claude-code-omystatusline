#!/bin/bash
# Tests cleanup_legacy_voice_reminder() from scripts/install.sh against a throwaway HOME-like tree.
# The function is extracted from the installer so the test exercises the real code.
set -u
cd "$(dirname "$0")/.." || exit 1
SRC=${INSTALL_SH:-scripts/install.sh}

work=$(mktemp -d "${TMPDIR:-/tmp}/cleanup-test.XXXXXX")
trap 'rm -rf "$work"' EXIT

start=$(grep -n '^cleanup_legacy_voice_reminder() {' "$SRC" | head -1 | cut -d: -f1)
if [ -z "$start" ]; then
    echo "[FAIL] cleanup_legacy_voice_reminder not found in $SRC"
    exit 1
fi
end=$(awk -v s="$start" 'NR>s && /^}$/ {print NR; exit}' "$SRC")
sed -n "${start},${end}p" "$SRC" > "$work/fn.sh"

FAILED=0
ok() { echo "[OK]   $1"; }
bad() { echo "[FAIL] $1"; FAILED=1; }
expect() {  # description, test-command...
    local d="$1"
    shift
    if "$@"; then ok "$d"; else bad "$d"; fi
}

# fresh layout: $CLAUDE_DIR/{commands, omystatusline/plugins/voice-reminder/commands}
setup() {
    rm -rf "${work:?}/claude"
    CLAUDE_DIR="$work/claude"
    INSTALL_DIR="$CLAUDE_DIR/omystatusline"
    mkdir -p "$CLAUDE_DIR/commands" "$INSTALL_DIR/plugins/voice-reminder/commands" "$INSTALL_DIR/bin"
    touch "$INSTALL_DIR/plugins/voice-reminder/commands/voice-reminder-on.md"
    ln -s "$INSTALL_DIR/plugins/voice-reminder/commands/voice-reminder-on.md" "$CLAUDE_DIR/commands/voice-reminder-on.md"
}
run_cleanup() {
    # shellcheck disable=SC1091
    ( . "$work/fn.sh"; cleanup_legacy_voice_reminder )
}

setup
run_cleanup; rc=$?
expect "returns 0 when something was removed" test "$rc" -eq 0
expect "removes the symlink into the plugin dir" test ! -e "$CLAUDE_DIR/commands/voice-reminder-on.md" -a ! -L "$CLAUDE_DIR/commands/voice-reminder-on.md"
expect "removes the plugin dir" test ! -d "$INSTALL_DIR/plugins/voice-reminder"
expect "removes plugins/ when it became empty" test ! -d "$INSTALL_DIR/plugins"
expect "keeps the rest of the install" test -d "$INSTALL_DIR/bin"

run_cleanup; rc=$?
expect "idempotent: returns 1 when nothing is left" test "$rc" -eq 1

setup
echo mine > "$CLAUDE_DIR/commands/voice-reminder-custom.md"
run_cleanup
expect "keeps a regular file with a matching name" test -f "$CLAUDE_DIR/commands/voice-reminder-custom.md"

setup
touch "$work/elsewhere.md"
ln -s "$work/elsewhere.md" "$CLAUDE_DIR/commands/voice-reminder-other.md"
run_cleanup
expect "keeps a symlink that points elsewhere" test -L "$CLAUDE_DIR/commands/voice-reminder-other.md"

setup
mkdir -p "$INSTALL_DIR/plugins/other-plugin"
run_cleanup
expect "keeps plugins/ when another plugin lives there" test -d "$INSTALL_DIR/plugins/other-plugin"
expect "still removes voice-reminder in that case" test ! -d "$INSTALL_DIR/plugins/voice-reminder"

setup
rm -rf "$INSTALL_DIR/plugins" "$CLAUDE_DIR/commands/voice-reminder-on.md"
run_cleanup; rc=$?
expect "fresh install (nothing to clean) returns 1" test "$rc" -eq 1

exit "$FAILED"
