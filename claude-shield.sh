#!/usr/bin/env bash
# ============================================================================
# CC-Privacy-Shield - Claude Code Tracking Data Cleanup Tool
# https://github.com/StanleyChanH/CC-Privacy-Shield
#
# A privacy tool to clear Claude Code tracking data with interactive
# tiered cleanup, bilingual support, and dry-run mode.
#
# License: MIT
# ============================================================================

set -euo pipefail

VERSION="1.0.0"
SCRIPT_NAME="CC-Privacy-Shield"
CLAUDE_CONFIG="$HOME/.claude.json"
CLAUDE_DIR="$HOME/.claude"
BACKUP_BASE="$HOME/.claude-shield-backups"

# ============================================================================
# Colors
# ============================================================================
if [[ -t 1 ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    DIM='\033[2m'
    NC='\033[0m'
else
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' BOLD='' DIM='' NC=''
fi

# ============================================================================
# Internationalization
# ============================================================================
LANG_CODE="en"

# Default to system locale
if [[ -n "${LANG:-}" ]]; then
    case "$LANG" in
        zh_CN*|zh_TW*|zh_HK*|zh_SG*) LANG_CODE="zh" ;;
    esac
fi

declare -A MSG

i18n() {
    local key="$1"
    echo "${MSG[${LANG_CODE}:${key}]:-${key}}"
}

load_translations() {
    # English
    MSG[en:header]="${BOLD}${CYAN}╔══════════════════════════════════════════════════════╗${NC}
${BOLD}${CYAN}║${NC}  ${BOLD}${SCRIPT_NAME} v${VERSION}${NC}
${BOLD}${CYAN}║${NC}  Claude Code Tracking Data Cleanup Tool
${BOLD}${CYAN}╚══════════════════════════════════════════════════════╝${NC}"

    MSG[en:menu_level1]="  ${GREEN}[1]${NC} Level 1 - Reset Device IDs"
    MSG[en:menu_level2]="  ${GREEN}[2]${NC} Level 2 - Clear Telemetry Data"
    MSG[en:menu_level3]="  ${GREEN}[3]${NC} Level 3 - Clear Session History"
    MSG[en:menu_level4]="  ${GREEN}[4]${NC} Level 4 - Clear OAuth Association"
    MSG[en:menu_level5]="  ${GREEN}[5]${NC} Level 5 - Full Reset (Nuclear Option)"
    MSG[en:menu_level6]="  ${BLUE}[6]${NC} Auto-Cleanup Setup"
    MSG[en:menu_level7]="  ${BLUE}[7]${NC} Status Check"
    MSG[en:menu_exit]="  ${DIM}[0] Exit${NC}"
    MSG[en:menu_prompt]="\n  ${BOLD}Select [0-7]:${NC} "

    MSG[en:dry_run_prefix]="${YELLOW}[DRY-RUN]${NC} "
    MSG[en:backup_created]="Backup created: %s"
    MSG[en:backup_skip]="Dry-run mode: skip backup"
    MSG[en:confirm]="Are you sure you want to proceed? [y/N]: "
    MSG[en:cancelled]="Operation cancelled."
    MSG[en:done]="${GREEN}Done!${NC}"
    MSG[en:no_config]="No Claude Code configuration found (%s)"
    MSG[en:files_removed]="Removed: %s"
    MSG[en:fields_removed]="Removed fields from %s: %s"
    MSG[en:fields_not_found]="No tracking fields found in %s"
    MSG[en:not_found]="Not found: %s"
    MSG[en:size_info]="  Size: %s"

    MSG[en:l1_title]="${BOLD}Level 1: Reset Device IDs${NC}"
    MSG[en:l1_desc]="Reset tracking identifiers. You will appear as a new device."
    MSG[en:l1_fields]="Fields to remove: userID, anonymousId, firstStartTime, claudeCodeFirstTokenDate"
    MSG[en:l1_effect]="Effect: Next launch generates brand new tracking IDs."

    MSG[en:l2_title]="${BOLD}Level 2: Clear Telemetry Data${NC}"
    MSG[en:l2_desc]="Remove cached analytics events and feature flag data."
    MSG[en:l2_targets]="Targets: telemetry/, statsig/, stats-cache.json"
    MSG[en:l2_effect]="Effect: Locally cached analytics data is deleted."

    MSG[en:l3_title]="${BOLD}Level 3: Clear Session History${NC}"
    MSG[en:l3_desc]="Remove all session traces, command history, and file edit logs."
    MSG[en:l3_targets]="Targets: history.jsonl, sessions/, paste-cache/, shell-snapshots/, session-env/, file-history/, debug/"
    MSG[en:l3_effect]="Effect: All local session traces are deleted. Normal usage unaffected."

    MSG[en:l4_title]="${BOLD}Level 4: Clear OAuth Association${NC}"
    MSG[en:l4_desc]="Remove account linkage. You will need to re-login."
    MSG[en:l4_targets]="Targets: OAuth tokens + account cache fields"
    MSG[en:l4_effect]="Effect: Account association severed. Re-login required."

    MSG[en:l5_title]="${BOLD}Level 5: Full Reset (Nuclear Option)${NC}"
    MSG[en:l5_desc]="Complete wipe. Equivalent to a fresh install."
    MSG[en:l5_warning]="${RED}WARNING: This deletes ALL Claude Code data!${NC}"
    MSG[en:l5_effect]="Effect: All configurations, history, memory, skills, plugins erased."

    MSG[en:l6_title]="${BOLD}Auto-Cleanup Setup${NC}"
    MSG[en:l6_desc]="Configure periodic automatic cleanup via crontab."
    MSG[en:l6_set]="Setting up daily cleanup at 3:00 AM..."
    MSG[en:l6_set_success]="Crontab entry added. Cleanup runs daily at 3:00 AM."
    MSG[en:l6_remove]="Removing auto-cleanup crontab entry..."
    MSG[en:l6_remove_success]="Crontab entry removed."
    MSG[en:l6_exists]="Auto-cleanup is already configured."
    MSG[en:l6_not_set]="Auto-cleanup is not configured."
    MSG[en:l6_options]="  [1] Enable daily cleanup\n  [2] Disable auto-cleanup\n  [0] Back"

    MSG[en:l7_title]="${BOLD}Status Check${NC}"
    MSG[en:l7_tracking]="Tracking Data Status"
    MSG[en:l7_present]="${GREEN}[PRESENT]${NC}"
    MSG[en:l7_absent]="${DIM}[ABSENT]${NC}"
    MSG[en:l7_total]="Total size: %s"

    MSG[en:auto_clean_header]="\n# CC-Privacy-Shield daily cleanup"

    # Chinese
    MSG[zh:header]="${BOLD}${CYAN}╔══════════════════════════════════════════════════════╗${NC}
${BOLD}${CYAN}║${NC}  ${BOLD}${SCRIPT_NAME} v${VERSION}${NC}
${BOLD}${CYAN}║${NC}  Claude Code 追踪数据清除工具
${BOLD}${CYAN}╚══════════════════════════════════════════════════════╝${NC}"

    MSG[zh:menu_level1]="  ${GREEN}[1]${NC} 第一级 - 重置设备标识"
    MSG[zh:menu_level2]="  ${GREEN}[2]${NC} 第二级 - 清除遥测数据"
    MSG[zh:menu_level3]="  ${GREEN}[3]${NC} 第三级 - 清除会话历史"
    MSG[zh:menu_level4]="  ${GREEN}[4]${NC} 第四级 - 清除 OAuth 关联"
    MSG[zh:menu_level5]="  ${GREEN}[5]${NC} 第五级 - 完全重置（核弹选项）"
    MSG[zh:menu_level6]="  ${BLUE}[6]${NC} 自动清理设置"
    MSG[zh:menu_level7]="  ${BLUE}[7]${NC} 状态检查"
    MSG[zh:menu_exit]="  ${DIM}[0] 退出${NC}"
    MSG[zh:menu_prompt]="\n  ${BOLD}请选择 [0-7]:${NC} "

    MSG[zh:dry_run_prefix]="${YELLOW}[模拟运行]${NC} "
    MSG[zh:backup_created]="备份已创建: %s"
    MSG[zh:backup_skip]="模拟运行模式: 跳过备份"
    MSG[zh:confirm]="确认执行？[y/N]: "
    MSG[zh:cancelled]="操作已取消。"
    MSG[zh:done]="${GREEN}完成！${NC}"
    MSG[zh:no_config]="未找到 Claude Code 配置文件 (%s)"
    MSG[zh:files_removed]="已删除: %s"
    MSG[zh:fields_removed]="已从 %s 中删除字段: %s"
    MSG[zh:fields_not_found]="在 %s 中未找到追踪字段"
    MSG[zh:not_found]="未找到: %s"
    MSG[zh:size_info]="  大小: %s"

    MSG[zh:l1_title]="${BOLD}第一级: 重置设备标识${NC}"
    MSG[zh:l1_desc]="重置跨会话追踪标识。执行后你将表现为一台全新设备。"
    MSG[zh:l1_fields]="将删除字段: userID, anonymousId, firstStartTime, claudeCodeFirstTokenDate"
    MSG[zh:l1_effect]="效果: 下次启动时会生成全新的追踪 ID。"

    MSG[zh:l2_title]="${BOLD}第二级: 清除遥测数据${NC}"
    MSG[zh:l2_desc]="删除本地缓存的分析事件和特性开关数据。"
    MSG[zh:l2_targets]="目标: telemetry/, statsig/, stats-cache.json"
    MSG[zh:l2_effect]="效果: 本地缓存的遥测数据被清除。"

    MSG[zh:l3_title]="${BOLD}第三级: 清除会话历史${NC}"
    MSG[zh:l3_desc]="删除所有会话痕迹、命令历史和文件编辑记录。"
    MSG[zh:l3_targets]="目标: history.jsonl, sessions/, paste-cache/, shell-snapshots/, session-env/, file-history/, debug/"
    MSG[zh:l3_effect]="效果: 所有本地会话痕迹被删除，不影响正常使用。"

    MSG[zh:l4_title]="${BOLD}第四级: 清除 OAuth 关联${NC}"
    MSG[zh:l4_desc]="删除账号关联。执行后需要重新登录。"
    MSG[zh:l4_targets]="目标: OAuth 令牌 + 账号缓存字段"
    MSG[zh:l4_effect]="效果: 账号关联断开，需要重新登录。"

    MSG[zh:l5_title]="${BOLD}第五级: 完全重置（核弹选项）${NC}"
    MSG[zh:l5_desc]="完全清除，等同于全新安装。"
    MSG[zh:l5_warning]="${RED}警告: 这将删除所有 Claude Code 数据！${NC}"
    MSG[zh:l5_effect]="效果: 所有配置、历史、记忆、技能、插件设置全部清除。"

    MSG[zh:l6_title]="${BOLD}自动清理设置${NC}"
    MSG[zh:l6_desc]="配置定期自动清理（通过 crontab）。"
    MSG[zh:l6_set]="正在设置每天凌晨 3:00 自动清理..."
    MSG[zh:l6_set_success]="Crontab 已添加。每天凌晨 3:00 自动清理。"
    MSG[zh:l6_remove]="正在移除自动清理 crontab 条目..."
    MSG[zh:l6_remove_success]="Crontab 条目已移除。"
    MSG[zh:l6_exists]="自动清理已配置。"
    MSG[zh:l6_not_set]="未配置自动清理。"
    MSG[zh:l6_options]="  [1] 启用每日自动清理\n  [2] 禁用自动清理\n  [0] 返回"

    MSG[zh:l7_title]="${BOLD}状态检查${NC}"
    MSG[zh:l7_tracking]="追踪数据状态"
    MSG[zh:l7_present]="${GREEN}[存在]${NC}"
    MSG[zh:l7_absent]="${DIM}[不存在]${NC}"
    MSG[zh:l7_total]="总大小: %s"

    MSG[zh:auto_clean_header]="\n# CC-Privacy-Shield 每日自动清理"
}

# ============================================================================
# Utility Functions
# ============================================================================

print_header() {
    printf "\n$(i18n header)\n\n"
}

log_action() {
    local prefix=""
    if [[ "${DRY_RUN:-false}" == "true" ]]; then
        prefix="$(i18n dry_run_prefix)"
    fi
    printf "${prefix}%s\n" "$1"
}

human_size() {
    local bytes=$1
    if (( bytes < 1024 )); then
        printf "%d B" "$bytes"
    elif (( bytes < 1048576 )); then
        printf "%.1f KB" "$(echo "scale=1; $bytes/1024" | bc)"
    else
        printf "%.1f MB" "$(echo "scale=1; $bytes/1048576" | bc)"
    fi
}

get_size() {
    local path="$1"
    if [[ -e "$path" ]]; then
        if [[ -d "$path" ]]; then
            du -sk "$path" 2>/dev/null | cut -f1 | awk '{print $1 * 1024}'
        else
            wc -c < "$path" 2>/dev/null || echo 0
        fi
    else
        echo 0
    fi
}

confirm() {
    local msg="${1:-$(i18n confirm)}"
    printf "%s" "$msg"
    read -r response
    case "$response" in
        [yY][eE][sS]|[yY]) return 0 ;;
        *) return 1 ;;
    esac
}

backup_config() {
    if [[ "${DRY_RUN:-false}" == "true" ]]; then
        log_action "$(i18n backup_skip)"
        return 0
    fi

    local timestamp
    timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_dir="${BACKUP_BASE}/${timestamp}"
    mkdir -p "$backup_dir"

    # Backup config file
    if [[ -f "$CLAUDE_CONFIG" ]]; then
        cp "$CLAUDE_CONFIG" "$backup_dir/"
    fi

    # Backup important subdirectories
    for item in CLAUDE.md settings.json skills hooks projects; do
        if [[ -e "${CLAUDE_DIR}/${item}" ]]; then
            cp -r "${CLAUDE_DIR}/${item}" "$backup_dir/" 2>/dev/null || true
        fi
    done

    log_action "$(printf "$(i18n backup_created)" "$backup_dir")"
}

remove_paths() {
    local paths=("$@")
    local removed=()

    for path in "${paths[@]}"; do
        if [[ -e "$path" ]]; then
            if [[ "${DRY_RUN:-false}" == "true" ]]; then
                log_action "$(printf "$(i18n files_removed)" "$path")"
            else
                rm -rf "$path"
                removed+=("$path")
            fi
        else
            local msg
            msg="$(printf "$(i18n not_found)" "$path")"
            [[ "${DRY_RUN:-false}" != "true" ]] && log_action "$msg"
        fi
    done

    if [[ ${#removed[@]} -gt 0 && "${DRY_RUN:-false}" != "true" ]]; then
        for r in "${removed[@]}"; do
            log_action "$(printf "$(i18n files_removed)" "$r")"
        done
    fi
}

json_remove_fields() {
    local file="$1"
    shift
    local fields=("$@")

    if [[ ! -f "$file" ]]; then
        log_action "$(printf "$(i18n no_config)" "$file")"
        return 1
    fi

    if [[ "${DRY_RUN:-false}" == "true" ]]; then
        for field in "${fields[@]}"; do
            log_action "$(printf "$(i18n fields_removed)" "$file" "$field")"
        done
        return 0
    fi

    if ! command -v python3 &>/dev/null; then
        # Fallback: use sed for simple field removal
        for field in "${fields[@]}"; do
            sed -i.bak "/\"${field}\"/d" "$file" && rm -f "${file}.bak"
        done
        log_action "$(printf "$(i18n fields_removed)" "$file" "$(IFS=,; echo "${fields[*]}")")"
        return 0
    fi

    local result
    result=$(python3 -c "
import json, sys
fields = sys.argv[1:]
with open('$file', 'r') as f:
    d = json.load(f)
removed = [k for k in fields if k in d]
for k in removed:
    del d[k]
with open('$file', 'w') as f:
    json.dump(d, f, indent=2)
    f.write('\n')
print(','.join(removed) if removed else '')
" "${fields[@]}" 2>&1)

    if [[ -n "$result" ]]; then
        log_action "$(printf "$(i18n fields_removed)" "$file" "$result")"
    else
        log_action "$(printf "$(i18n fields_not_found)" "$file")"
    fi
}

remove_keychain() {
    if [[ "$(uname -s)" != "Darwin" ]]; then
        return 0
    fi

    local entries=("claude-code" "claude-code-credentials")
    for entry in "${entries[@]}"; do
        if [[ "${DRY_RUN:-false}" == "true" ]]; then
            log_action "$(printf "$(i18n files_removed)" "Keychain: ${entry}")"
        else
            security delete-generic-password -s "$entry" 2>/dev/null || true
        fi
    done
}

# ============================================================================
# Level Functions
# ============================================================================

level1_reset_ids() {
    printf "\n$(i18n l1_title)\n"
    printf "  %s\n" "$(i18n l1_desc)"
    printf "  %s\n" "$(i18n l1_fields)"
    printf "  %s\n\n" "$(i18n l1_effect)"

    if ! confirm; then
        printf "  %s\n" "$(i18n cancelled)"
        return 0
    fi

    json_remove_fields "$CLAUDE_CONFIG" \
        "userID" "anonymousId" "firstStartTime" "claudeCodeFirstTokenDate"

    printf "  %s\n\n" "$(i18n done)"
}

level2_clear_telemetry() {
    printf "\n$(i18n l2_title)\n"
    printf "  %s\n" "$(i18n l2_desc)"
    printf "  %s\n" "$(i18n l2_targets)"
    printf "  %s\n\n" "$(i18n l2_effect)"

    if ! confirm; then
        printf "  %s\n" "$(i18n cancelled)"
        return 0
    fi

    remove_paths \
        "${CLAUDE_DIR}/telemetry" \
        "${CLAUDE_DIR}/statsig" \
        "${CLAUDE_DIR}/stats-cache.json"

    printf "  %s\n\n" "$(i18n done)"
}

level3_clear_sessions() {
    printf "\n$(i18n l3_title)\n"
    printf "  %s\n" "$(i18n l3_desc)"
    printf "  %s\n" "$(i18n l3_targets)"
    printf "  %s\n\n" "$(i18n l3_effect)"

    if ! confirm; then
        printf "  %s\n" "$(i18n cancelled)"
        return 0
    fi

    remove_paths \
        "${CLAUDE_DIR}/history.jsonl" \
        "${CLAUDE_DIR}/sessions" \
        "${CLAUDE_DIR}/paste-cache" \
        "${CLAUDE_DIR}/shell-snapshots" \
        "${CLAUDE_DIR}/session-env" \
        "${CLAUDE_DIR}/file-history" \
        "${CLAUDE_DIR}/debug"

    printf "  %s\n\n" "$(i18n done)"
}

level4_clear_oauth() {
    printf "\n$(i18n l4_title)\n"
    printf "  %s\n" "$(i18n l4_desc)"
    printf "  %s\n" "$(i18n l4_targets)"
    printf "  %s\n\n" "$(i18n l4_effect)"

    if ! confirm; then
        printf "  %s\n" "$(i18n cancelled)"
        return 0
    fi

    # Remove keychain entries (macOS only)
    remove_keychain

    # Remove OAuth-related fields from config
    json_remove_fields "$CLAUDE_CONFIG" \
        "oauthAccount" \
        "s1mAccessCache" \
        "groveConfigCache" \
        "passesEligibilityCache" \
        "clientDataCache" \
        "cachedExtraUsageDisabledReason" \
        "githubRepoPaths"

    printf "  %s\n\n" "$(i18n done)"
}

level5_full_reset() {
    printf "\n$(i18n l5_title)\n"
    printf "  %s\n" "$(i18n l5_desc)"
    printf "  %s\n" "$(i18n l5_warning)"
    printf "  %s\n\n" "$(i18n l5_effect)"

    if ! confirm; then
        printf "  %s\n" "$(i18n cancelled)"
        return 0
    fi

    # Force backup even with confirmation
    backup_config

    remove_paths \
        "$CLAUDE_DIR" \
        "$CLAUDE_CONFIG"

    remove_keychain

    printf "  %s\n\n" "$(i18n done)"
}

# ============================================================================
# Auto-Cleanup Setup
# ============================================================================

level6_auto_clean() {
    printf "\n$(i18n l6_title)\n"
    printf "  %s\n\n" "$(i18n l6_desc)"

    # Check current status
    if crontab -l 2>/dev/null | grep -q "CC-Privacy-Shield"; then
        printf "  %s\n\n" "$(i18n l6_exists)"
    else
        printf "  %s\n\n" "$(i18n l6_not_set)"
    fi

    printf "%s\n" "$(i18n l6_options)"
    printf "  ${BOLD}Select [0-2]:${NC} "
    read -r choice

    case "$choice" in
        1)
            if [[ "${DRY_RUN:-false}" == "true" ]]; then
                log_action "$(i18n l6_set)"
                return 0
            fi

            printf "  %s\n" "$(i18n l6_set)"

            # Get this script's path
            local script_path
            script_path="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

            # Add crontab entry
            (crontab -l 2>/dev/null | grep -v "CC-Privacy-Shield"; echo "0 3 * * * ${script_path} --level 1-3 --lang ${LANG_CODE} >> ${BACKUP_BASE}/clean.log 2>&1$(i18n auto_clean_header)") | crontab -

            printf "  %s\n" "$(i18n l6_set_success)"
            ;;
        2)
            if [[ "${DRY_RUN:-false}" == "true" ]]; then
                log_action "$(i18n l6_remove)"
                return 0
            fi

            printf "  %s\n" "$(i18n l6_remove)"
            crontab -l 2>/dev/null | grep -v "CC-Privacy-Shield" | crontab -
            printf "  %s\n" "$(i18n l6_remove_success)"
            ;;
        0)
            return 0
            ;;
    esac
    printf "\n"
}

# ============================================================================
# Status Check
# ============================================================================

level7_status() {
    printf "\n$(i18n l7_title)\n"
    printf "%s\n" "$(printf '  %.0s' {1..60} | tr ' ' '-')"

    local total_bytes=0

    check_item() {
        local label="$1"
        local path="$2"
        local status size_bytes

        if [[ -e "$path" ]]; then
            status="$(i18n l7_present)"
            size_bytes=$(get_size "$path")
            total_bytes=$((total_bytes + size_bytes))
            printf "  %-35s %s  %s\n" "$label" "$status" "$(printf "$(i18n size_info)" "$(human_size "$size_bytes")")"
        else
            status="$(i18n l7_absent)"
            printf "  %-35s %s\n" "$label" "$status"
        fi
    }

    # Config file tracking fields
    if [[ -f "$CLAUDE_CONFIG" ]]; then
        printf "  ${BOLD}~/.claude.json${NC}\n"
        for field in userID anonymousId firstStartTime claudeCodeFirstTokenDate oauthAccount; do
            if command -v python3 &>/dev/null; then
                local has_field
                has_field=$(python3 -c "
import json
with open('$CLAUDE_CONFIG') as f:
    d = json.load(f)
print('yes' if '$field' in d else 'no')
" 2>/dev/null || echo "no")
                if [[ "$has_field" == "yes" ]]; then
                    printf "    %-33s %s\n" "$field" "$(i18n l7_present)"
                else
                    printf "    %-33s %s\n" "$field" "$(i18n l7_absent)"
                fi
            fi
        done
        local config_size
        config_size=$(get_size "$CLAUDE_CONFIG")
        total_bytes=$((total_bytes + config_size))
        printf "\n"
    fi

    # Directories and files
    check_item "telemetry/"       "${CLAUDE_DIR}/telemetry"
    check_item "statsig/"         "${CLAUDE_DIR}/statsig"
    check_item "stats-cache.json" "${CLAUDE_DIR}/stats-cache.json"
    check_item "history.jsonl"    "${CLAUDE_DIR}/history.jsonl"
    check_item "sessions/"        "${CLAUDE_DIR}/sessions"
    check_item "paste-cache/"     "${CLAUDE_DIR}/paste-cache"
    check_item "file-history/"    "${CLAUDE_DIR}/file-history"
    check_item "shell-snapshots/" "${CLAUDE_DIR}/shell-snapshots"
    check_item "session-env/"     "${CLAUDE_DIR}/session-env"
    check_item "debug/"           "${CLAUDE_DIR}/debug"

    printf "%s\n" "$(printf '  %.0s' {1..60} | tr ' ' '-')"
    printf "  $(i18n l7_total)\n\n" "$(human_size "$total_bytes")"
}

# ============================================================================
# Non-Interactive Mode
# ============================================================================

run_level() {
    local level="$1"
    case "$level" in
        1) level1_reset_ids ;;
        2) level2_clear_telemetry ;;
        3) level3_clear_sessions ;;
        4) level4_clear_oauth ;;
        5) level5_full_reset ;;
        1-3)
            level1_reset_ids
            level2_clear_telemetry
            level3_clear_sessions
            ;;
        1-5|all)
            level1_reset_ids
            level2_clear_telemetry
            level3_clear_sessions
            level4_clear_oauth
            level5_full_reset
            ;;
        *) printf "Unknown level: %s\n" "$level"; return 1 ;;
    esac
}

# ============================================================================
# Interactive Menu
# ============================================================================

interactive_menu() {
    while true; do
        print_header
        printf "%s\n" "$(i18n menu_level1)"
        printf "%s\n" "$(i18n menu_level2)"
        printf "%s\n" "$(i18n menu_level3)"
        printf "%s\n" "$(i18n menu_level4)"
        printf "%s\n" "$(i18n menu_level5)"
        printf "%s\n" "$(i18n menu_level6)"
        printf "%s\n" "$(i18n menu_level7)"
        printf "%s\n" "$(i18n menu_exit)"
        printf "$(i18n menu_prompt)"

        read -r choice
        case "$choice" in
            1) level1_reset_ids ;;
            2) level2_clear_telemetry ;;
            3) level3_clear_sessions ;;
            4) level4_clear_oauth ;;
            5) level5_full_reset ;;
            6) level6_auto_clean ;;
            7) level7_status ;;
            0|q|Q) printf "\n  Goodbye!\n\n"; exit 0 ;;
            *) printf "\n  Invalid choice.\n" ;;
        esac

        printf "\n  ${DIM}Press Enter to continue...${NC}"
        read -r
    done
}

# ============================================================================
# Argument Parsing
# ============================================================================

usage() {
    cat <<EOF
${SCRIPT_NAME} v${VERSION} - Claude Code Tracking Data Cleanup Tool

Usage: $0 [OPTIONS]

Options:
  -l, --lang zh|en     Language (default: auto-detect)
  -d, --dry-run        Simulate without making changes
  -L, --level LEVEL    Run specific level non-interactively (1-5, 1-3, 1-5/all)
  -s, --status         Show tracking data status
  -h, --help           Show this help
  -v, --version        Show version

Examples:
  $0                          Interactive menu
  $0 --dry-run                Interactive menu (simulate)
  $0 --level 1                Reset device IDs only
  $0 --level 1-3 --lang zh   Levels 1-3 in Chinese
  $0 --status                 Check current status
EOF
}

DRY_RUN=false
CLI_LEVEL=""
SHOW_STATUS=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -l|--lang)
            LANG_CODE="$2"
            shift 2
            ;;
        -d|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -L|--level)
            CLI_LEVEL="$2"
            shift 2
            ;;
        -s|--status)
            SHOW_STATUS=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -v|--version)
            printf "%s v%s\n" "$SCRIPT_NAME" "$VERSION"
            exit 0
            ;;
        *)
            printf "Unknown option: %s\n" "$1"
            usage
            exit 1
            ;;
    esac
done

# ============================================================================
# Main
# ============================================================================

load_translations

if [[ "$SHOW_STATUS" == "true" ]]; then
    level7_status
    exit 0
fi

if [[ -n "$CLI_LEVEL" ]]; then
    print_header
    run_level "$CLI_LEVEL"
    exit 0
fi

interactive_menu
