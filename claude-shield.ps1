# ============================================================================
# CC-Privacy-Shield - Claude Code Tracking Data Cleanup Tool (Windows)
# https://github.com/StanleyChanH/CC-Privacy-Shield
#
# A privacy tool to clear Claude Code tracking data with interactive
# tiered cleanup, bilingual support, and dry-run mode.
#
# License: MIT
# ============================================================================

[CmdletBinding()]
param(
    [ValidateSet("zh","en")]
    [string]$Lang = "",
    [switch]$DryRun,
    [string]$Level = "",
    [switch]$Status,
    [switch]$Help,
    [switch]$ShowVersion
)

$ErrorActionPreference = "Stop"
$Script:VERSION = "1.0.0"
$Script:NAME = "CC-Privacy-Shield"
$Script:CLAUDE_CONFIG = Join-Path $env:USERPROFILE ".claude.json"
$Script:CLAUDE_DIR = Join-Path $env:USERPROFILE ".claude"
$Script:BACKUP_BASE = Join-Path $env:USERPROFILE ".claude-shield-backups"

# ============================================================================
# Encoding Setup
# ============================================================================
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# ============================================================================
# Language Detection
# ============================================================================
if ($Lang -eq "") {
    $sysLang = [System.Globalization.CultureInfo]::CurrentUICulture.Name
    if ($sysLang -match "^zh") {
        $Script:LangCode = "zh"
    } else {
        $Script:LangCode = "en"
    }
} else {
    $Script:LangCode = $Lang
}

# ============================================================================
# Colors
# ============================================================================
function Write-Color($text) {
    # Strip ANSI codes on older PowerShell
    if ($PSVersionTable.PSVersion.Major -lt 7) {
        $text = $text -replace '\x1b\[[0-9;]*m', ''
    }
    Write-Host $text
}

# ============================================================================
# Translations
# ============================================================================
$Script:MSG = @{}

function i18n($key) {
    $fullKey = "${Script:LangCode}:${key}"
    if ($Script:MSG.ContainsKey($fullKey)) {
        return $Script:MSG[$fullKey]
    }
    return $key
}

function Load-Translations {
    # ---- English ----
    $Script:MSG["en:header"] = @"
  ============================================================
  ${Script:NAME} v${Script:VERSION}
  Claude Code Tracking Data Cleanup Tool
  ============================================================
"@

    $Script:MSG["en:menu_level1"] = "  [1] Level 1 - Reset Device IDs"
    $Script:MSG["en:menu_level2"] = "  [2] Level 2 - Clear Telemetry Data"
    $Script:MSG["en:menu_level3"] = "  [3] Level 3 - Clear Session History"
    $Script:MSG["en:menu_level4"] = "  [4] Level 4 - Clear OAuth Association"
    $Script:MSG["en:menu_level5"] = "  [5] Level 5 - Full Reset (Nuclear Option)"
    $Script:MSG["en:menu_level6"] = "  [6] Auto-Cleanup Setup"
    $Script:MSG["en:menu_level7"] = "  [7] Status Check"
    $Script:MSG["en:menu_exit"]   = "  [0] Exit"
    $Script:MSG["en:menu_prompt"] = "  Select [0-7]: "

    $Script:MSG["en:dry_run_prefix"] = "[DRY-RUN] "
    $Script:MSG["en:backup_created"] = "Backup created: {0}"
    $Script:MSG["en:backup_skip"] = "Dry-run mode: skip backup"
    $Script:MSG["en:confirm"] = "Are you sure you want to proceed? [y/N]: "
    $Script:MSG["en:cancelled"] = "Operation cancelled."
    $Script:MSG["en:done"] = "Done!"
    $Script:MSG["en:no_config"] = "No Claude Code configuration found ({0})"
    $Script:MSG["en:files_removed"] = "Removed: {0}"
    $Script:MSG["en:fields_removed"] = "Removed fields from {0}: {1}"
    $Script:MSG["en:fields_not_found"] = "No tracking fields found in {0}"
    $Script:MSG["en:not_found"] = "Not found: {0}"
    $Script:MSG["en:size_info"] = "  Size: {0}"

    $Script:MSG["en:l1_title"]   = "Level 1: Reset Device IDs"
    $Script:MSG["en:l1_desc"]    = "Reset tracking identifiers. You will appear as a new device."
    $Script:MSG["en:l1_fields"]  = "Fields to remove: userID, anonymousId, firstStartTime, claudeCodeFirstTokenDate"
    $Script:MSG["en:l1_effect"]  = "Effect: Next launch generates brand new tracking IDs."

    $Script:MSG["en:l2_title"]   = "Level 2: Clear Telemetry Data"
    $Script:MSG["en:l2_desc"]    = "Remove cached analytics events and feature flag data."
    $Script:MSG["en:l2_targets"] = "Targets: telemetry\, statsig\, stats-cache.json"
    $Script:MSG["en:l2_effect"]  = "Effect: Locally cached analytics data is deleted."

    $Script:MSG["en:l3_title"]   = "Level 3: Clear Session History"
    $Script:MSG["en:l3_desc"]    = "Remove all session traces, command history, and file edit logs."
    $Script:MSG["en:l3_targets"] = "Targets: history.jsonl, sessions\, paste-cache\, shell-snapshots\, session-env\, file-history\, debug\"
    $Script:MSG["en:l3_effect"]  = "Effect: All local session traces are deleted. Normal usage unaffected."

    $Script:MSG["en:l4_title"]   = "Level 4: Clear OAuth Association"
    $Script:MSG["en:l4_desc"]    = "Remove account linkage. You will need to re-login."
    $Script:MSG["en:l4_targets"] = "Targets: OAuth tokens + account cache fields"
    $Script:MSG["en:l4_effect"]  = "Effect: Account association severed. Re-login required."

    $Script:MSG["en:l5_title"]   = "Level 5: Full Reset (Nuclear Option)"
    $Script:MSG["en:l5_desc"]    = "Complete wipe. Equivalent to a fresh install."
    $Script:MSG["en:l5_warning"] = "WARNING: This deletes ALL Claude Code data!"
    $Script:MSG["en:l5_effect"]  = "Effect: All configurations, history, memory, skills, plugins erased."

    $Script:MSG["en:l6_title"]   = "Auto-Cleanup Setup"
    $Script:MSG["en:l6_desc"]    = "Configure periodic automatic cleanup via Task Scheduler."
    $Script:MSG["en:l6_set"]     = "Setting up daily cleanup at 3:00 AM..."
    $Script:MSG["en:l6_set_success"] = "Scheduled task created. Cleanup runs daily at 3:00 AM."
    $Script:MSG["en:l6_remove"]  = "Removing scheduled task..."
    $Script:MSG["en:l6_remove_success"] = "Scheduled task removed."
    $Script:MSG["en:l6_exists"]  = "Auto-cleanup is already configured."
    $Script:MSG["en:l6_not_set"] = "Auto-cleanup is not configured."
    $Script:MSG["en:l6_options"] = "  [1] Enable daily cleanup`n  [2] Disable auto-cleanup`n  [0] Back"
    $Script:MSG["en:l6_task_name"] = "CC-Privacy-Shield-Daily"

    $Script:MSG["en:l7_title"]    = "Status Check"
    $Script:MSG["en:l7_tracking"] = "Tracking Data Status"
    $Script:MSG["en:l7_present"]  = "[PRESENT]"
    $Script:MSG["en:l7_absent"]   = "[ABSENT]"
    $Script:MSG["en:l7_total"]    = "Total size: {0}"

    # ---- Chinese ----
    $Script:MSG["zh:header"] = @"
  ============================================================
  ${Script:NAME} v${Script:VERSION}
  Claude Code 追踪数据清除工具
  ============================================================
"@

    $Script:MSG["zh:menu_level1"] = "  [1] 第一级 - 重置设备标识"
    $Script:MSG["zh:menu_level2"] = "  [2] 第二级 - 清除遥测数据"
    $Script:MSG["zh:menu_level3"] = "  [3] 第三级 - 清除会话历史"
    $Script:MSG["zh:menu_level4"] = "  [4] 第四级 - 清除 OAuth 关联"
    $Script:MSG["zh:menu_level5"] = "  [5] 第五级 - 完全重置（核弹选项）"
    $Script:MSG["zh:menu_level6"] = "  [6] 自动清理设置"
    $Script:MSG["zh:menu_level7"] = "  [7] 状态检查"
    $Script:MSG["zh:menu_exit"]   = "  [0] 退出"
    $Script:MSG["zh:menu_prompt"] = "  请选择 [0-7]: "

    $Script:MSG["zh:dry_run_prefix"] = "[模拟运行] "
    $Script:MSG["zh:backup_created"] = "备份已创建: {0}"
    $Script:MSG["zh:backup_skip"] = "模拟运行模式: 跳过备份"
    $Script:MSG["zh:confirm"] = "确认执行？[y/N]: "
    $Script:MSG["zh:cancelled"] = "操作已取消。"
    $Script:MSG["zh:done"] = "完成！"
    $Script:MSG["zh:no_config"] = "未找到 Claude Code 配置文件 ({0})"
    $Script:MSG["zh:files_removed"] = "已删除: {0}"
    $Script:MSG["zh:fields_removed"] = "已从 {0} 中删除字段: {1}"
    $Script:MSG["zh:fields_not_found"] = "在 {0} 中未找到追踪字段"
    $Script:MSG["zh:not_found"] = "未找到: {0}"
    $Script:MSG["zh:size_info"] = "  大小: {0}"

    $Script:MSG["zh:l1_title"]   = "第一级: 重置设备标识"
    $Script:MSG["zh:l1_desc"]    = "重置跨会话追踪标识。执行后你将表现为一台全新设备。"
    $Script:MSG["zh:l1_fields"]  = "将删除字段: userID, anonymousId, firstStartTime, claudeCodeFirstTokenDate"
    $Script:MSG["zh:l1_effect"]  = "效果: 下次启动时会生成全新的追踪 ID。"

    $Script:MSG["zh:l2_title"]   = "第二级: 清除遥测数据"
    $Script:MSG["zh:l2_desc"]    = "删除本地缓存的分析事件和特性开关数据。"
    $Script:MSG["zh:l2_targets"] = "目标: telemetry\, statsig\, stats-cache.json"
    $Script:MSG["zh:l2_effect"]  = "效果: 本地缓存的遥测数据被清除。"

    $Script:MSG["zh:l3_title"]   = "第三级: 清除会话历史"
    $Script:MSG["zh:l3_desc"]    = "删除所有会话痕迹、命令历史和文件编辑记录。"
    $Script:MSG["zh:l3_targets"] = "目标: history.jsonl, sessions\, paste-cache\, shell-snapshots\, session-env\, file-history\, debug\"
    $Script:MSG["zh:l3_effect"]  = "效果: 所有本地会话痕迹被删除，不影响正常使用。"

    $Script:MSG["zh:l4_title"]   = "第四级: 清除 OAuth 关联"
    $Script:MSG["zh:l4_desc"]    = "删除账号关联。执行后需要重新登录。"
    $Script:MSG["zh:l4_targets"] = "目标: OAuth 令牌 + 账号缓存字段"
    $Script:MSG["zh:l4_effect"]  = "效果: 账号关联断开，需要重新登录。"

    $Script:MSG["zh:l5_title"]   = "第五级: 完全重置（核弹选项）"
    $Script:MSG["zh:l5_desc"]    = "完全清除，等同于全新安装。"
    $Script:MSG["zh:l5_warning"] = "警告: 这将删除所有 Claude Code 数据！"
    $Script:MSG["zh:l5_effect"]  = "效果: 所有配置、历史、记忆、技能、插件设置全部清除。"

    $Script:MSG["zh:l6_title"]   = "自动清理设置"
    $Script:MSG["zh:l6_desc"]    = "配置定期自动清理（通过任务计划程序）。"
    $Script:MSG["zh:l6_set"]     = "正在设置每天凌晨 3:00 自动清理..."
    $Script:MSG["zh:l6_set_success"] = "计划任务已创建。每天凌晨 3:00 自动清理。"
    $Script:MSG["zh:l6_remove"]  = "正在移除计划任务..."
    $Script:MSG["zh:l6_remove_success"] = "计划任务已移除。"
    $Script:MSG["zh:l6_exists"]  = "自动清理已配置。"
    $Script:MSG["zh:l6_not_set"] = "未配置自动清理。"
    $Script:MSG["zh:l6_options"] = "  [1] 启用每日自动清理`n  [2] 禁用自动清理`n  [0] 返回"
    $Script:MSG["zh:l6_task_name"] = "CC-Privacy-Shield-Daily"

    $Script:MSG["zh:l7_title"]    = "状态检查"
    $Script:MSG["zh:l7_tracking"] = "追踪数据状态"
    $Script:MSG["zh:l7_present"]  = "[存在]"
    $Script:MSG["zh:l7_absent"]   = "[不存在]"
    $Script:MSG["zh:l7_total"]    = "总大小: {0}"
}

# ============================================================================
# Utility Functions
# ============================================================================

function Get-HumanSize {
    param([long]$Bytes)
    if ($Bytes -lt 1024) { return "${Bytes} B" }
    elseif ($Bytes -lt 1048576) { return "{0:N1} KB" -f ($Bytes / 1024) }
    else { return "{0:N1} MB" -f ($Bytes / 1048576) }
}

function Get-PathSize {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 0 }
    try {
        if ((Get-Item $Path).PSIsContainer) {
            return (Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue |
                    Measure-Object -Property Length -Sum).Sum
        } else {
            return (Get-Item $Path -Force).Length
        }
    } catch { return 0 }
}

function Confirm-Action {
    param([string]$Message = (i18n "confirm"))
    Write-Host -NoNewline $Message
    $response = Read-Host
    return ($response -match "^[yY]")
}

function Write-Action {
    param([string]$Text)
    $prefix = ""
    if ($DryRun) { $prefix = (i18n "dry_run_prefix") }
    Write-Host "$prefix$Text"
}

function Backup-Config {
    if ($DryRun) {
        Write-Action (i18n "backup_skip")
        return
    }

    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $backupDir = Join-Path $Script:BACKUP_BASE $timestamp
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

    if (Test-Path $Script:CLAUDE_CONFIG) {
        Copy-Item $Script:CLAUDE_CONFIG $backupDir
    }

    foreach ($item in @("CLAUDE.md", "settings.json", "skills", "hooks", "projects")) {
        $src = Join-Path $Script:CLAUDE_DIR $item
        if (Test-Path $src) {
            Copy-Item $src $backupDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    Write-Action ((i18n "backup_created") -f $backupDir)
}

function Remove-Paths {
    param([string[]]$Paths)

    foreach ($path in $Paths) {
        if (Test-Path $path) {
            if ($DryRun) {
                Write-Action ((i18n "files_removed") -f $path)
            } else {
                Remove-Item $path -Recurse -Force -ErrorAction SilentlyContinue
                Write-Action ((i18n "files_removed") -f $path)
            }
        } else {
            if (-not $DryRun) {
                Write-Action ((i18n "not_found") -f $path)
            }
        }
    }
}

function Remove-JsonFields {
    param(
        [string]$File,
        [string[]]$Fields
    )

    if (-not (Test-Path $File)) {
        Write-Action ((i18n "no_config") -f $File)
        return
    }

    if ($DryRun) {
        foreach ($field in $Fields) {
            Write-Action ((i18n "fields_removed") -f $File, $field)
        }
        return
    }

    try {
        $json = Get-Content $File -Raw -Encoding UTF8 | ConvertFrom-Json
        $removed = @()

        foreach ($field in $Fields) {
            if (Get-Member -InputObject $json -Name $field -MemberType NoteProperty -ErrorAction SilentlyContinue) {
                $json.PSObject.Properties.Remove($field)
                $removed += $field
            }
        }

        if ($removed.Count -gt 0) {
            $json | ConvertTo-Json -Depth 100 | Set-Content $File -Encoding UTF8
            Write-Action ((i18n "fields_removed") -f $File, ($removed -join ", "))
        } else {
            Write-Action ((i18n "fields_not_found") -f $File)
        }
    } catch {
        Write-Host "Error modifying JSON: $_" -ForegroundColor Red
    }
}

function Remove-WindowsCredentials {
    $entries = @("claude-code", "claude-code-credentials")
    foreach ($entry in $entries) {
        if ($DryRun) {
            Write-Action ((i18n "files_removed") -f "Credential: ${entry}")
        } else {
            try {
                cmdkey /list 2>$null | Select-String $entry | ForEach-Object {
                    cmdkey /delete:$entry 2>$null
                }
            } catch {
                # Silently skip if credential not found
            }
        }
    }
}

# ============================================================================
# Level Functions
# ============================================================================

function Invoke-Level1 {
    Write-Host ""
    Write-Host (i18n "l1_title")
    Write-Host "  $(i18n 'l1_desc')"
    Write-Host "  $(i18n 'l1_fields')"
    Write-Host "  $(i18n 'l1_effect')"
    Write-Host ""

    if (-not (Confirm-Action)) {
        Write-Host "  $(i18n 'cancelled')"
        return
    }

    Remove-JsonFields -File $Script:CLAUDE_CONFIG -Fields @(
        "userID", "anonymousId", "firstStartTime", "claudeCodeFirstTokenDate"
    )

    Write-Host "  $(i18n 'done')"
    Write-Host ""
}

function Invoke-Level2 {
    Write-Host ""
    Write-Host (i18n "l2_title")
    Write-Host "  $(i18n 'l2_desc')"
    Write-Host "  $(i18n 'l2_targets')"
    Write-Host "  $(i18n 'l2_effect')"
    Write-Host ""

    if (-not (Confirm-Action)) {
        Write-Host "  $(i18n 'cancelled')"
        return
    }

    Remove-Paths @(
        (Join-Path $Script:CLAUDE_DIR "telemetry")
        (Join-Path $Script:CLAUDE_DIR "statsig")
        (Join-Path $Script:CLAUDE_DIR "stats-cache.json")
    )

    Write-Host "  $(i18n 'done')"
    Write-Host ""
}

function Invoke-Level3 {
    Write-Host ""
    Write-Host (i18n "l3_title")
    Write-Host "  $(i18n 'l3_desc')"
    Write-Host "  $(i18n 'l3_targets')"
    Write-Host "  $(i18n 'l3_effect')"
    Write-Host ""

    if (-not (Confirm-Action)) {
        Write-Host "  $(i18n 'cancelled')"
        return
    }

    Remove-Paths @(
        (Join-Path $Script:CLAUDE_DIR "history.jsonl")
        (Join-Path $Script:CLAUDE_DIR "sessions")
        (Join-Path $Script:CLAUDE_DIR "paste-cache")
        (Join-Path $Script:CLAUDE_DIR "shell-snapshots")
        (Join-Path $Script:CLAUDE_DIR "session-env")
        (Join-Path $Script:CLAUDE_DIR "file-history")
        (Join-Path $Script:CLAUDE_DIR "debug")
    )

    Write-Host "  $(i18n 'done')"
    Write-Host ""
}

function Invoke-Level4 {
    Write-Host ""
    Write-Host (i18n "l4_title")
    Write-Host "  $(i18n 'l4_desc')"
    Write-Host "  $(i18n 'l4_targets')"
    Write-Host "  $(i18n 'l4_effect')"
    Write-Host ""

    if (-not (Confirm-Action)) {
        Write-Host "  $(i18n 'cancelled')"
        return
    }

    Remove-WindowsCredentials

    Remove-JsonFields -File $Script:CLAUDE_CONFIG -Fields @(
        "oauthAccount",
        "s1mAccessCache",
        "groveConfigCache",
        "passesEligibilityCache",
        "clientDataCache",
        "cachedExtraUsageDisabledReason",
        "githubRepoPaths"
    )

    Write-Host "  $(i18n 'done')"
    Write-Host ""
}

function Invoke-Level5 {
    Write-Host ""
    Write-Host (i18n "l5_title")
    Write-Host "  $(i18n 'l5_desc')"
    Write-Host "  $(i18n 'l5_warning')"
    Write-Host "  $(i18n 'l5_effect')"
    Write-Host ""

    if (-not (Confirm-Action)) {
        Write-Host "  $(i18n 'cancelled')"
        return
    }

    Backup-Config

    Remove-Paths @(
        $Script:CLAUDE_DIR
        $Script:CLAUDE_CONFIG
    )

    Remove-WindowsCredentials

    Write-Host "  $(i18n 'done')"
    Write-Host ""
}

# ============================================================================
# Auto-Cleanup Setup
# ============================================================================

function Invoke-Level6 {
    Write-Host ""
    Write-Host (i18n "l6_title")
    Write-Host "  $(i18n 'l6_desc')"
    Write-Host ""

    $taskName = (i18n "l6_task_name")
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue

    if ($existingTask) {
        Write-Host "  $(i18n 'l6_exists')"
    } else {
        Write-Host "  $(i18n 'l6_not_set')"
    }
    Write-Host ""

    Write-Host (i18n "l6_options")
    Write-Host -NoNewline "  Select [0-2]: "
    $choice = Read-Host

    switch ($choice) {
        "1" {
            if ($DryRun) {
                Write-Action (i18n "l6_set")
                return
            }

            Write-Host "  $(i18n 'l6_set')"

            $scriptPath = $MyInvocation.PSCommandPath
            if (-not $scriptPath) { $scriptPath = $PSCommandPath }

            # Remove existing task if any
            if ($existingTask) {
                Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
            }

            # Create action
            $action = New-ScheduledTaskAction `
                -Execute "powershell.exe" `
                -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`" -Level 1-3 -Lang $($Script:LangCode)"

            # Create trigger (daily at 3:00 AM)
            $trigger = New-ScheduledTaskTrigger -Daily -At "3:00AM"

            # Create settings
            $settings = New-ScheduledTaskSettingsSet `
                -StartWhenAvailable `
                -DontStopIfGoingOnBatteries `
                -AllowStartIfOnBatteries

            # Register task
            Register-ScheduledTask `
                -TaskName $taskName `
                -Action $action `
                -Trigger $trigger `
                -Settings $settings `
                -Description "CC-Privacy-Shield daily privacy cleanup" `
                -Force | Out-Null

            Write-Host "  $(i18n 'l6_set_success')"
        }
        "2" {
            if ($DryRun) {
                Write-Action (i18n "l6_remove")
                return
            }

            Write-Host "  $(i18n 'l6_remove')"
            if ($existingTask) {
                Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
            }
            Write-Host "  $(i18n 'l6_remove_success')"
        }
        "0" { return }
    }
    Write-Host ""
}

# ============================================================================
# Status Check
# ============================================================================

function Invoke-Level7 {
    Write-Host ""
    Write-Host (i18n "l7_title")
    Write-Host "  --------------------------------------------------------------"

    $totalBytes = [long]0

    function Check-Item {
        param([string]$Label, [string]$Path)

        if (Test-Path $Path) {
            $status = (i18n "l7_present")
            $sizeBytes = (Get-PathSize $Path)
            $script:totalBytes += $sizeBytes
            $sizeStr = (i18n "size_info") -f (Get-HumanSize $sizeBytes)
            Write-Host ("  {0,-35} {1}  {2}" -f $Label, $status, $sizeStr)
        } else {
            $status = (i18n "l7_absent")
            Write-Host ("  {0,-35} {1}" -f $Label, $status)
        }
    }

    # Config file fields
    if (Test-Path $Script:CLAUDE_CONFIG) {
        Write-Host "  .claude.json"
        try {
            $json = Get-Content $Script:CLAUDE_CONFIG -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($field in @("userID", "anonymousId", "firstStartTime", "claudeCodeFirstTokenDate", "oauthAccount")) {
                if (Get-Member -InputObject $json -Name $field -MemberType NoteProperty -ErrorAction SilentlyContinue) {
                    Write-Host ("    {0,-33} {1}" -f $field, (i18n "l7_present"))
                } else {
                    Write-Host ("    {0,-33} {1}" -f $field, (i18n "l7_absent"))
                }
            }
        } catch {
            Write-Host "    (unable to read config)"
        }
        $configSize = (Get-PathSize $Script:CLAUDE_CONFIG)
        $totalBytes += $configSize
        Write-Host ""
    }

    # Directories and files
    Check-Item "telemetry\"       (Join-Path $Script:CLAUDE_DIR "telemetry")
    Check-Item "statsig\"         (Join-Path $Script:CLAUDE_DIR "statsig")
    Check-Item "stats-cache.json" (Join-Path $Script:CLAUDE_DIR "stats-cache.json")
    Check-Item "history.jsonl"    (Join-Path $Script:CLAUDE_DIR "history.jsonl")
    Check-Item "sessions\"        (Join-Path $Script:CLAUDE_DIR "sessions")
    Check-Item "paste-cache\"     (Join-Path $Script:CLAUDE_DIR "paste-cache")
    Check-Item "file-history\"    (Join-Path $Script:CLAUDE_DIR "file-history")
    Check-Item "shell-snapshots\" (Join-Path $Script:CLAUDE_DIR "shell-snapshots")
    Check-Item "session-env\"     (Join-Path $Script:CLAUDE_DIR "session-env")
    Check-Item "debug\"           (Join-Path $Script:CLAUDE_DIR "debug")

    Write-Host "  --------------------------------------------------------------"
    Write-Host ("  " + ((i18n "l7_total") -f (Get-HumanSize $totalBytes)))
    Write-Host ""
}

# ============================================================================
# Non-Interactive Mode
# ============================================================================

function Invoke-ByLevel {
    param([string]$LevelStr)

    switch ($LevelStr) {
        "1"    { Invoke-Level1 }
        "2"    { Invoke-Level2 }
        "3"    { Invoke-Level3 }
        "4"    { Invoke-Level4 }
        "5"    { Invoke-Level5 }
        "1-3"  { Invoke-Level1; Invoke-Level2; Invoke-Level3 }
        "1-5"  { Invoke-Level1; Invoke-Level2; Invoke-Level3; Invoke-Level4; Invoke-Level5 }
        "all"  { Invoke-Level1; Invoke-Level2; Invoke-Level3; Invoke-Level4; Invoke-Level5 }
        default { Write-Host "Unknown level: $LevelStr"; exit 1 }
    }
}

# ============================================================================
# Interactive Menu
# ============================================================================

function Show-Menu {
    while ($true) {
        Write-Host ""
        Write-Host (i18n "header")
        Write-Host ""
        Write-Host (i18n "menu_level1")
        Write-Host (i18n "menu_level2")
        Write-Host (i18n "menu_level3")
        Write-Host (i18n "menu_level4")
        Write-Host (i18n "menu_level5")
        Write-Host (i18n "menu_level6")
        Write-Host (i18n "menu_level7")
        Write-Host (i18n "menu_exit")
        Write-Host -NoNewline (i18n "menu_prompt")

        $choice = Read-Host

        switch ($choice) {
            "1" { Invoke-Level1 }
            "2" { Invoke-Level2 }
            "3" { Invoke-Level3 }
            "4" { Invoke-Level4 }
            "5" { Invoke-Level5 }
            "6" { Invoke-Level6 }
            "7" { Invoke-Level7 }
            "0" { Write-Host "`n  Goodbye!`n"; return }
            "q" { Write-Host "`n  Goodbye!`n"; return }
            default { Write-Host "`n  Invalid choice." }
        }

        Write-Host "  Press Enter to continue..." -NoNewline
        Read-Host
    }
}

# ============================================================================
# Entry Point
# ============================================================================

Load-Translations

if ($Help) {
    Write-Host @"
${Script:NAME} v${Script:VERSION} - Claude Code Tracking Data Cleanup Tool

Usage: $($MyInvocation.MyCommand.Name) [OPTIONS]

Options:
  -Lang zh|en       Language (default: auto-detect)
  -DryRun           Simulate without making changes
  -Level LEVEL      Run specific level (1-5, 1-3, 1-5/all)
  -Status           Show tracking data status
  -Help             Show this help
  -ShowVersion      Show version

Examples:
  .\claude-shield.ps1                        Interactive menu
  .\claude-shield.ps1 -DryRun                Interactive menu (simulate)
  .\claude-shield.ps1 -Level 1               Reset device IDs only
  .\claude-shield.ps1 -Level 1-3 -Lang zh    Levels 1-3 in Chinese
  .\claude-shield.ps1 -Status                Check current status
"@
    exit 0
}

if ($ShowVersion) {
    Write-Host "${Script:NAME} v${Script:VERSION}"
    exit 0
}

if ($Status) {
    Invoke-Level7
    exit 0
}

if ($Level -ne "") {
    Write-Host ""
    Write-Host (i18n "header")
    Invoke-ByLevel $Level
    exit 0
}

Show-Menu
