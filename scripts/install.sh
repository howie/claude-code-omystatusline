#!/bin/bash

# Claude Code omystatusline Interactive Installer
# Claude Code omystatusline 互動式安裝程式

set -e

# 顏色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 安裝目錄
INSTALL_DIR="$HOME/.claude/omystatusline"
CLAUDE_DIR="$HOME/.claude"
OUTPUT_DIR="output"
BINARY_NAME="statusline-go"
WRAPPER_SCRIPT="statusline-wrapper.sh"
BASH_SCRIPT="statusline.sh"

# 預設語系：英文
LANG_CHOICE="en"

# ============================================================================
# 多語系訊息定義
# ============================================================================

# 訊息函式：根據語系返回對應文字
msg() {
    local key="$1"

    case "$LANG_CHOICE" in
        zh)
            case "$key" in
                # 標題
                "title") echo "Claude Code omystatusline - 互動式安裝程式" ;;

                # 語系選擇
                "lang_prompt") echo "請選擇語言 / Choose Language" ;;
                "lang_en") echo "English" ;;
                "lang_zh") echo "繁體中文" ;;
                "invalid_choice") echo "無效的選擇，使用預設英文" ;;

                # 步驟標題
                "step_check_deps") echo "步驟 1/4: 檢查系統相依套件" ;;
                "step_compile") echo "步驟 2/4: 編譯 statusline 二進制檔案" ;;
                "step_install") echo "步驟 3/4: 安裝檔案到 $INSTALL_DIR" ;;
                "step_config") echo "步驟 4/4: 設定 Claude Code" ;;

                # 相依性檢查
                "go_not_found") echo "未找到 Go。請先安裝 Go 1.16 或更高版本。" ;;
                "install_methods") echo "安裝方式：" ;;
                "found_go") echo "找到 Go:" ;;
                "git_not_found") echo "未找到 Git。部分功能可能無法使用。" ;;
                "found_git") echo "找到 Git:" ;;

                # 編譯
                "compiling") echo "正在編譯 $BINARY_NAME..." ;;
                "compile_success") echo "編譯完成" ;;
                "compile_failed") echo "編譯失敗" ;;

                # 安裝檔案
                "creating_dir") echo "建立安裝目錄..." ;;
                "dir_created") echo "目錄已建立" ;;
                "copying_files") echo "複製主要檔案..." ;;
                "files_installed") echo "主要檔案已安裝" ;;
                "install_complete") echo "所有檔案已安裝完成" ;;

                # 設定
                "found_config") echo "發現現有設定檔" ;;
                "update_config_q") echo "是否要更新設定？" ;;
                "creating_config") echo "建立新的設定檔" ;;
                "backup_config") echo "已備份現有設定" ;;
                "config_statusline") echo "已設定狀態列" ;;
                "legacy_cleaned") echo "已清理舊版 voice-reminder 外掛（目錄與 slash command 連結）" ;;
                "config_merge_failed") echo "無法合併現有設定（settings.json 內容格式不符預期），已保留原檔不動；請手動加入 statusLine" ;;

                # 完成摘要
                "install_success") echo "✓ 安裝完成！" ;;
                "installed_files") echo "已安裝的檔案：" ;;
                "config_location") echo "設定檔位置：" ;;
                "next_steps") echo "下一步：" ;;
                "next_1") echo "1. 重新啟動 Claude Code 或開始新的對話" ;;
                "next_2") echo "2. 你應該會看到新的狀態列顯示" ;;
                "more_info") echo "更多資訊：" ;;
                "readme_link") echo "- README: https://github.com/howie/claude-code-omystatusline" ;;
                "thanks") echo "感謝使用 Claude Code omystatusline！" ;;

                *) echo "$key" ;;
            esac
            ;;

        *)  # 預設英文
            case "$key" in
                # Title
                "title") echo "Claude Code omystatusline - Interactive Installer" ;;

                # Language selection
                "lang_prompt") echo "Choose Language / 請選擇語言" ;;
                "lang_en") echo "English" ;;
                "lang_zh") echo "繁體中文 (Traditional Chinese)" ;;
                "invalid_choice") echo "Invalid choice, using default English" ;;

                # Step titles
                "step_check_deps") echo "Step 1/4: Checking System Dependencies" ;;
                "step_compile") echo "Step 2/4: Compiling statusline binary" ;;
                "step_install") echo "Step 3/4: Installing files to $INSTALL_DIR" ;;
                "step_config") echo "Step 4/4: Configuring Claude Code" ;;

                # Dependency check
                "go_not_found") echo "Go not found. Please install Go 1.16 or higher." ;;
                "install_methods") echo "Installation methods:" ;;
                "found_go") echo "Found Go:" ;;
                "git_not_found") echo "Git not found. Some features may not work." ;;
                "found_git") echo "Found Git:" ;;

                # Compilation
                "compiling") echo "Compiling $BINARY_NAME..." ;;
                "compile_success") echo "Compilation completed" ;;
                "compile_failed") echo "Compilation failed" ;;

                # Installing files
                "creating_dir") echo "Creating installation directory..." ;;
                "dir_created") echo "Directory created" ;;
                "copying_files") echo "Copying main files..." ;;
                "files_installed") echo "Main files installed" ;;
                "install_complete") echo "All files installed successfully" ;;

                # Configuration
                "found_config") echo "Found existing configuration" ;;
                "update_config_q") echo "Would you like to update the configuration?" ;;
                "creating_config") echo "Creating new configuration file" ;;
                "backup_config") echo "Backed up existing configuration" ;;
                "config_statusline") echo "Configured status line" ;;
                "legacy_cleaned") echo "Removed the legacy voice-reminder plugin (directory and slash command links)" ;;
                "config_merge_failed") echo "Could not merge the existing settings (unexpected settings.json content); left it untouched. Please add statusLine manually" ;;

                # Completion summary
                "install_success") echo "✓ Installation Complete!" ;;
                "installed_files") echo "Installed files:" ;;
                "config_location") echo "Configuration location:" ;;
                "next_steps") echo "Next steps:" ;;
                "next_1") echo "1. Restart Claude Code or start a new conversation" ;;
                "next_2") echo "2. You should see the new status line display" ;;
                "more_info") echo "More information:" ;;
                "readme_link") echo "- README: https://github.com/howie/claude-code-omystatusline" ;;
                "thanks") echo "Thank you for using Claude Code omystatusline!" ;;

                *) echo "$key" ;;
            esac
            ;;
    esac
}

# ============================================================================
# 顯示函式
# ============================================================================

# 顯示標題
show_header() {
    clear
    echo -e "${CYAN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC}                                                                ${CYAN}║${NC}"
    echo -e "${CYAN}║${NC}      ${BLUE}$(msg "title")${NC}"
    local padding=$((64 - ${#title_text}))
    printf "${CYAN}║${NC}%*s${CYAN}║${NC}\n" $padding ""
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# 顯示進度
show_progress() {
    echo -e "${GREEN}✓${NC} $1"
}

# 顯示錯誤
show_error() {
    echo -e "${RED}✗${NC} $1"
}

# 顯示警告
show_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# 顯示資訊
show_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# 詢問是非題
ask_yes_no() {
    local question="$1"
    local default="$2"
    local response

    if [ "$default" = "y" ]; then
        echo -ne "${CYAN}?${NC} $question ${GREEN}[Y/n]${NC}: "
    else
        echo -ne "${CYAN}?${NC} $question ${YELLOW}[y/N]${NC}: "
    fi

    read -r response
    response=$(echo "$response" | tr '[:upper:]' '[:lower:]')

    if [ -z "$response" ]; then
        response="$default"
    fi

    [ "$response" = "y" ] || [ "$response" = "yes" ]
}

# ============================================================================
# 語系選擇
# ============================================================================

choose_language() {
    clear
    echo -e "${CYAN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC}                                                                ${CYAN}║${NC}"
    echo -e "${CYAN}║${NC}         ${BLUE}Claude Code omystatusline${NC}                         ${CYAN}║${NC}"
    echo -e "${CYAN}║${NC}                                                                ${CYAN}║${NC}"
    echo -e "${CYAN}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    echo -e "${CYAN}?${NC} $(msg "lang_prompt")"
    echo "  1. $(msg "lang_en")"
    echo "  2. $(msg "lang_zh")"
    echo -ne "${CYAN}Choose / 選擇 (1-2) [1]${NC}: "

    read -r lang_input

    case "$lang_input" in
        2)
            LANG_CHOICE="zh"
            ;;
        1|"")
            LANG_CHOICE="en"
            ;;
        *)
            LANG_CHOICE="en"
            show_warning "$(msg "invalid_choice")"
            sleep 1
            ;;
    esac

    echo ""
    sleep 1
}

# ============================================================================
# 安裝步驟
# ============================================================================

# 檢查相依套件
check_dependencies() {
    show_header
    echo -e "${BLUE}$(msg "step_check_deps")${NC}"
    echo ""

    # 檢查 Go
    if ! command -v go &> /dev/null; then
        show_error "$(msg "go_not_found")"
        echo ""
        show_info "$(msg "install_methods")"
        echo "  macOS:   brew install go"
        echo "  Ubuntu:  sudo apt-get install golang"
        echo "  Fedora:  sudo dnf install golang"
        exit 1
    else
        local go_version=$(go version | awk '{print $3}')
        show_progress "$(msg "found_go") $go_version"
    fi

    # 檢查 Git
    if ! command -v git &> /dev/null; then
        show_warning "$(msg "git_not_found")"
    else
        show_progress "$(msg "found_git") $(git --version | awk '{print $3}')"
    fi

    echo ""
    sleep 1
}

# 編譯二進制檔案
compile_binary() {
    show_header
    echo -e "${BLUE}$(msg "step_compile")${NC}"
    echo ""

    show_info "$(msg "compiling")"
    # 編譯新的 cmd/statusline 目錄下的主程式
    mkdir -p "$OUTPUT_DIR"
    if go build -ldflags="-s -w" -o "$OUTPUT_DIR/$BINARY_NAME" ./cmd/statusline 2>&1; then
        show_progress "$(msg "compile_success")"
    else
        show_error "$(msg "compile_failed")"
        exit 1
    fi

    echo ""
    sleep 1
}

# 清理舊版安裝留下的 voice-reminder 外掛（目錄與 slash command 符號連結）。
# 只刪「指向本專案 plugins/voice-reminder/ 的符號連結」；使用者自己放的同名檔案不動。
# 有清理到東西才回傳 0。
cleanup_legacy_voice_reminder() {
    local removed=1 link target
    for link in "$CLAUDE_DIR"/commands/voice-reminder-*.md; do
        [ -L "$link" ] || continue
        target=$(readlink "$link")
        case "$target" in
            *omystatusline/plugins/voice-reminder/*)
                rm -f "$link"
                removed=0
                ;;
        esac
    done
    if [ -d "$INSTALL_DIR/plugins/voice-reminder" ]; then
        rm -rf "$INSTALL_DIR/plugins/voice-reminder"
        removed=0
    fi
    # plugins/ 若因此變空就一併移除；裡面還有別的東西則保留
    rmdir "$INSTALL_DIR/plugins" 2> /dev/null || true
    return "$removed"
}

# 安裝檔案
install_files() {
    show_header
    echo -e "${BLUE}$(msg "step_install")${NC}"
    echo ""

    # 建立目錄結構
    show_info "$(msg "creating_dir")"
    mkdir -p "$INSTALL_DIR/bin"
    mkdir -p "$INSTALL_DIR/scripts"
    show_progress "$(msg "dir_created")"

    # 複製 statusline 主要檔案
    show_info "$(msg "copying_files")"
    cp "$OUTPUT_DIR/$BINARY_NAME" "$INSTALL_DIR/bin/$BINARY_NAME"
    cp "scripts/$WRAPPER_SCRIPT" "$INSTALL_DIR/bin/$WRAPPER_SCRIPT"
    cp "scripts/$BASH_SCRIPT" "$INSTALL_DIR/scripts/$BASH_SCRIPT"

    chmod +x "$INSTALL_DIR/bin/$BINARY_NAME"
    chmod +x "$INSTALL_DIR/bin/$WRAPPER_SCRIPT"
    chmod +x "$INSTALL_DIR/scripts/$BASH_SCRIPT"

    show_progress "$(msg "files_installed")"

    if cleanup_legacy_voice_reminder; then
        show_progress "$(msg "legacy_cleaned")"
    fi

    echo ""
    show_progress "$(msg "install_complete")"
    echo ""
    sleep 1
}

# 設定 Claude Code
configure_claude_code() {
    show_header
    echo -e "${BLUE}$(msg "step_config")${NC}"
    echo ""

    # 使用 settings.json（Claude Code v2.0.25+ 的新配置文件）
    CONFIG_FILE="$CLAUDE_DIR/settings.json"

    # 讀取現有設定
    if [ -f "$CONFIG_FILE" ]; then
        show_info "$(msg "found_config")"
        if ask_yes_no "$(msg "update_config_q")" "y"; then
            UPDATE_CONFIG=true
        else
            UPDATE_CONFIG=false
        fi
    else
        show_info "$(msg "creating_config")"
        UPDATE_CONFIG=true
    fi

    if [ "$UPDATE_CONFIG" = true ]; then
        # 備份現有設定
        if [ -f "$CONFIG_FILE" ]; then
            cp "$CONFIG_FILE" "$CONFIG_FILE.backup.$(date +%Y%m%d%H%M%S)"
            show_progress "$(msg "backup_config")"
        fi

        # 讀取現有配置以保留其他設定（如 mcpServers, alwaysThinkingEnabled 等）
        EXISTING_CONFIG=""
        if ls "$CONFIG_FILE.backup."* 1> /dev/null 2>&1; then
            LATEST_BACKUP=$(ls -t "$CONFIG_FILE.backup."* 2>/dev/null | head -1)
            if [ -n "$LATEST_BACKUP" ]; then
                EXISTING_CONFIG=$(cat "$LATEST_BACKUP")
            fi
        fi

        if [ -n "$EXISTING_CONFIG" ] && command -v jq &> /dev/null; then
            # 同時移除舊版安裝寫入、指向已淘汰 voice-reminder 外掛的 hooks（其他內容原樣保留，
            # 規則見 scripts/strip-legacy-voice-hooks.jq）。先寫入暫存檔，jq 成功才覆寫
            # settings.json；失敗時原檔不動（直接 `> "$CONFIG_FILE"` 會在 jq 執行前就把它清空）。
            MERGED_CONFIG=$(mktemp "${TMPDIR:-/tmp}/omystatusline-settings.XXXXXX")
            if echo "$EXISTING_CONFIG" | jq \
                --arg wrapper "$INSTALL_DIR/bin/$WRAPPER_SCRIPT" \
                -f "scripts/strip-legacy-voice-hooks.jq" > "$MERGED_CONFIG"; then
                cat "$MERGED_CONFIG" > "$CONFIG_FILE"
                rm -f "$MERGED_CONFIG"
            else
                rm -f "$MERGED_CONFIG"
                show_error "$(msg "config_merge_failed")"
                exit 1
            fi
        else
            cat > "$CONFIG_FILE" << EOF
{
  "statusLine": {
    "type": "command",
    "command": "$INSTALL_DIR/bin/$WRAPPER_SCRIPT",
    "padding": 0
  }
}
EOF
        fi
        show_progress "$(msg "config_statusline")"
    fi

    echo ""
    sleep 1
}

# 顯示安裝摘要
show_summary() {
    show_header
    echo -e "${GREEN}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║${NC}                                                                ${GREEN}║${NC}"
    echo -e "${GREEN}║${NC}                     ${BLUE}$(msg "install_success")${NC}                            ${GREEN}║${NC}"
    echo -e "${GREEN}║${NC}                                                                ${GREEN}║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    echo -e "${BLUE}$(msg "installed_files")${NC}"
    echo "  ✓ $INSTALL_DIR/bin/$BINARY_NAME"
    echo "  ✓ $INSTALL_DIR/bin/$WRAPPER_SCRIPT"
    echo "  ✓ $INSTALL_DIR/scripts/$BASH_SCRIPT"

    echo ""
    echo -e "${BLUE}$(msg "config_location")${NC}"
    echo "  ✓ $CLAUDE_DIR/settings.json"

    echo ""
    echo -e "${YELLOW}$(msg "next_steps")${NC}"
    echo "  $(msg "next_1")"
    echo "  $(msg "next_2")"

    echo ""
    echo -e "${CYAN}$(msg "more_info")${NC}"
    echo "  $(msg "readme_link")"

    echo ""
    echo -e "${GREEN}$(msg "thanks")${NC}"
    echo ""
}

# ============================================================================
# 主程式流程
# ============================================================================

main() {
    # 檢查是否在專案目錄 (檢查新的目錄結構)
    if [ ! -d "cmd/statusline" ] || [ ! -f "go.mod" ]; then
        show_error "Please run this script in the claude-code-omystatusline project directory"
        show_error "請在 claude-code-omystatusline 專案目錄中執行此腳本"
        exit 1
    fi

    # 選擇語系
    choose_language

    # 執行安裝步驟
    check_dependencies
    compile_binary
    install_files
    configure_claude_code
    show_summary

    # 清理暫存檔案
    rm -rf "$OUTPUT_DIR"
}

# 執行主程式
main
