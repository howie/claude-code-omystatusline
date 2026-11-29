#!/bin/bash
# Tests scripts/strip-legacy-voice-hooks.jq (used by install.sh to drop hooks that
# earlier installs wrote for the removed voice-reminder plugin).
# Needs jq; skips (exit 0) when it is missing.
set -u
cd "$(dirname "$0")/.." || exit 1
FILTER=${FILTER:-scripts/strip-legacy-voice-hooks.jq}
LEGACY=/home/u/.claude/omystatusline/plugins/voice-reminder/bin/voice-reminder
OTHER=/home/u/.claude/plugins/voice-reminder/run.sh

if ! command -v jq > /dev/null 2>&1; then
    echo "[SKIP] jq not installed"
    exit 0
fi
if [ ! -f "$FILTER" ]; then
    echo "[FAIL] missing $FILTER"
    exit 1
fi

FAILED=0
# check NAME INPUT_JSON JQ_ASSERTION_ON_OUTPUT  (assertion must print true)
check() {
    local name="$1" input="$2" assertion="$3" out rc=0
    out=$(printf '%s' "$input" | jq -c --arg wrapper /w.sh -f "$FILTER" 2>&1) || rc=$?
    if [ "$rc" -ne 0 ]; then
        echo "[FAIL] $name: jq exited $rc: $out"
        FAILED=1
        return
    fi
    if [ "$(printf '%s' "$out" | jq "$assertion" 2>&1)" = "true" ]; then
        echo "[OK]   $name"
    else
        echo "[FAIL] $name: output $out"
        FAILED=1
    fi
}

check "sets statusLine" '{}' '.statusLine.command == "/w.sh"'
check "removes legacy hook, keeps sibling hook in same group" \
    "{\"hooks\":{\"Stop\":[{\"hooks\":[{\"type\":\"command\",\"command\":\"$LEGACY\"},{\"type\":\"command\",\"command\":\"keep\"}]}]}}" \
    '.hooks.Stop[0].hooks == [{"type":"command","command":"keep"}]'
check "drops a group and event that only held legacy hooks" \
    "{\"hooks\":{\"Stop\":[{\"hooks\":[{\"command\":\"$LEGACY\"}]}],\"Other\":[{\"hooks\":[{\"command\":\"keep\"}]}]}}" \
    '(.hooks | has("Stop") | not) and (.hooks.Other | length == 1)'
check "removes empty hooks key when only legacy hooks existed" \
    "{\"hooks\":{\"Stop\":[{\"hooks\":[{\"command\":\"$LEGACY\"}]}]},\"x\":1}" \
    '(has("hooks") | not) and .x == 1'
check "keeps a different voice-reminder plugin outside omystatusline" \
    "{\"hooks\":{\"Stop\":[{\"hooks\":[{\"command\":\"$OTHER\"}]}]}}" \
    '.hooks.Stop[0].hooks[0].command == "'"$OTHER"'"'
check "keeps user groups that were already empty" \
    '{"hooks":{"Stop":[{"matcher":"m","hooks":[]}],"Empty":[]}}' \
    '(.hooks.Stop | length == 1) and (.hooks | has("Empty"))'
check "no crash on non-string command" \
    '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":5}]}]}}' \
    '.hooks.Stop[0].hooks[0].command == 5'
check "no crash on hook without command (http type)" \
    '{"hooks":{"Stop":[{"hooks":[{"type":"http","url":"x"}]}]}}' \
    '.hooks.Stop[0].hooks[0].url == "x"'
check "no crash when an event value is not an array" \
    '{"hooks":{"Stop":"foo"}}' '.hooks.Stop == "foo"'
check "no crash when hooks is not an object" '{"hooks":"foo"}' '.hooks == "foo"'
check "no crash when a group has no hooks field" \
    '{"hooks":{"X":[{"matcher":"m"}]}}' '.hooks.X == [{"matcher":"m"}]'
check "no crash when a hook entry is not an object" \
    '{"hooks":{"Stop":[{"hooks":["str"]}]}}' '.hooks.Stop[0].hooks == ["str"]'

exit "$FAILED"
