# FAQ / 常见问题

## Will clearing data affect my normal use of Claude Code? / 清除数据会影响 Claude Code 正常使用吗？

**No / 不会。** Levels 1-3 have no impact on functionality. Claude Code automatically generates new tracking IDs on next launch. Level 4 requires re-login. Level 5 resets to fresh install state.

**不会。** 第 1-3 级不影响功能。Claude Code 会在下次启动时自动生成新的追踪 ID。第 4 级需要重新登录。第 5 级重置为全新安装状态。

## How often should I clean up? / 应该多久清理一次？

Recommended: Level 1-2 daily, Level 3 weekly. Use the auto-cleanup feature (Menu option 6) to automate this.

建议：第 1-2 级每天执行，第 3 级每周执行。使用自动清理功能（菜单选项 6）自动执行。

## Do I need this if I use Bedrock/Vertex? / 使用 Bedrock/Vertex 还需要这个吗？

Less necessary. When using third-party cloud backends, the analytics code is completely skipped (`isAnalyticsDisabled()` returns true). However, local session data still accumulates.

不太需要。使用第三方云后端时，分析代码完全跳过。但本地会话数据仍会积累。

## What about my CLAUDE.md and settings? / 我的 CLAUDE.md 和设置会丢失吗？

Level 5 (Full Reset) will delete them, but the script automatically backs up `CLAUDE.md`, `settings.json`, `skills/`, and `hooks/` before deletion. Other levels do not touch these files.

第 5 级（完全重置）会删除它们，但脚本会在删除前自动备份 `CLAUDE.md`、`settings.json`、`skills/` 和 `hooks/`。其他级别不会触及这些文件。

## Is this tool affiliated with Anthropic? / 这个工具与 Anthropic 有关吗？

No. This is an independent community tool based on source code reverse analysis.

无关。这是一个独立的社区工具，基于源码逆向分析。

## Windows: "execution policy" error / Windows: "执行策略" 错误

Run this in PowerShell as Administrator:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Or run with bypass:

```powershell
powershell -ExecutionPolicy Bypass -File .\claude-shield.ps1
```

## Linux: python3 not found / Linux: 找不到 python3

Level 1 uses python3 for JSON operations. If unavailable, the script falls back to sed. Install python3 for best results:

```bash
# Ubuntu/Debian
sudo apt install python3

# Fedora
sudo dnf install python3
```

## How to restore from backup? / 如何从备份恢复？

Backups are stored in `~/.claude-shield-backups/` (Linux/macOS) or `%USERPROFILE%\.claude-shield-backups\` (Windows). Each backup is timestamped. To restore:

```bash
# Linux/macOS
cp -r ~/.claude-shield-backups/<timestamp>/CLAUDE.md ~/.claude/
cp -r ~/.claude-shield-backups/<timestamp>/settings.json ~/.claude/

# Windows
Copy-Item "$env:USERPROFILE\.claude-shield-backups\<timestamp>\CLAUDE.md" "$env:USERPROFILE\.claude\"
```
