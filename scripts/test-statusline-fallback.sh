#!/bin/bash
# scripts/statusline.sh（bash fallback）的 smoke test：驗證 context 百分比的分母
# 只信任 1000000 或 200000 的 context_window_size，其他值一律以 200000 計算。

set -u

# git hook 會注入這些變數；清掉才能確保測試目錄被視為非 git 目錄。
unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR

# macOS 上固定使用系統的 awk 與 stat，避免 Homebrew GNU 工具掩蓋相容性問題。
if [ "$(uname -s)" = "Darwin" ]; then
    PATH="/usr/bin:/bin:$PATH"
fi

command -v jq > /dev/null 2>&1 || { echo "[FAIL] 找不到 jq" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="$SCRIPT_DIR/statusline.sh"
TMP_ROOT="$(mktemp -d)" || exit 1
trap 'rm -rf "$TMP_ROOT"' EXIT
export GIT_CEILING_DIRECTORIES="$TMP_ROOT"

ESC="$(printf '\033')"
failures=0

# usage_row <input tokens>：產生一筆 main chain 用量紀錄
usage_row() {
    printf '{"isSidechain":false,"message":{"role":"assistant","usage":{"input_tokens":%d}}}\n' "$1"
}

# run_case <名稱> <context_window JSON> <預期百分比> [預期用量] [各列 input tokens...]
# 未指定各列時，transcript 只有一筆合計 100000 tokens 的用量。
run_case() {
    local name="$1" window="$2" want="$3" want_tokens="${4:-100k}"
    local home="$TMP_ROOT/$name"
    local work="$home/my current dir n"
    local transcript="$home/session transcript n.jsonl"
    mkdir -p "$work"

    if [ "$#" -gt 4 ]; then
        local tokens
        for tokens in "${@:5}"; do
            usage_row "$tokens"
        done > "$transcript"
    else
        printf '%s\n' '{"isSidechain":false,"message":{"role":"assistant","usage":{"input_tokens":1000,"cache_read_input_tokens":90000,"cache_creation_input_tokens":9000}}}' > "$transcript"
    fi

    local payload output
    payload=$(jq -n --arg dir "$work" --arg path "$transcript" --argjson window "$window" '{
        model: {display_name: "Sonnet n 5"},
        session_id: "smoke-session",
        workspace: {current_dir: $dir},
        transcript_path: $path,
        context_window: $window
    }')
    output=$(cd "$work" && printf '%s' "$payload" | HOME="$home" bash "$TARGET" 2>&1 | sed "s/${ESC}\[[0-9;]*m//g")

    local ok=1
    case "$output" in *" ${want}% ${want_tokens}"*) ;; *) ok=0 ;; esac
    case "$output" in *"Sonnet n 5]"*) ;; *) ok=0 ;; esac
    case "$output" in *"📂 my current dir n"*) ;; *) ok=0 ;; esac
    case "$output" in *"error"*) ok=0 ;; esac

    if [ "$ok" = 1 ]; then
        echo "[PASS] $name: ${want}%"
    else
        echo "[FAIL] $name: 預期 ${want}%，實際輸出："
        printf '%s\n' "$output"
        failures=$((failures + 1))
    fi
}

run_case window-1m '{"context_window_size": 1000000}' 10
run_case window-200k '{"context_window_size": 200000}' 50
run_case window-untrusted '{"context_window_size": 123456}' 50
run_case window-missing '{}' 50
# 取最後一筆非零用量：不是第一筆，也不是最大值；尾端的零用量列不可蓋掉它。
run_case latest-usage-grows '{"context_window_size": 200000}' 90 180k 10000 180000
run_case latest-usage-shrinks '{"context_window_size": 200000}' 20 40k 180000 40000 0

if [ "$failures" -ne 0 ]; then
    echo "[FAIL] bash fallback smoke test：$failures 個案例失敗" >&2
    exit 1
fi
echo "✓ bash fallback smoke test 通過"
