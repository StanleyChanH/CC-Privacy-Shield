<div align="center">
  <img src="banner.png" alt="CC-Privacy-Shield" width="720">
</div>

# CC-Privacy-Shield

> A privacy tool to clear Claude Code tracking data with interactive tiered cleanup, bilingual support (EN/CN), and dry-run mode.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: Linux | Windows](https://img.shields.io/badge/Platform-Linux%20%7C%20Windows-blue.svg)]()
[![Shell: Bash & PowerShell](https://img.shields.io/badge/Shell-Bash%20%26%20PowerShell-green.svg)]()

## Why?

Claude Code collects tracking data including device IDs, usage analytics, session history, and OAuth credentials. This data persists across sessions and is sent to Anthropic servers. CC-Privacy-Shield gives you control over what data stays on your machine.

> **This project is based on reverse analysis of Claude Code source code** (2026-03-31 leak snapshot, ~512K lines TypeScript).
> All file paths, field names, and data flow mappings have been verified against the actual source code.

## Features

- **5-tier cleanup levels** - from light ID reset to full nuclear wipe
- **Interactive terminal menu** - clear visual feedback, confirmation prompts
- **Dry-run mode** - preview what would be deleted without making changes
- **Bilingual** - English and Chinese (auto-detects system locale)
- **Auto-backup** - configs backed up before destructive operations
- **Status check** - see exactly what tracking data exists and its size
- **Auto-cleanup** - set up daily scheduled cleanup (cron/Task Scheduler)
- **Cross-platform** - Bash (Linux) + PowerShell (Windows)

## Quick Start

### Linux

```bash
# One-line install
curl -fsSL https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.sh | bash

# Or download and run
curl -fsSL https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.sh -o claude-shield.sh
chmod +x claude-shield.sh
./claude-shield.sh
```

### Windows (PowerShell)

```powershell
# One-line run
irm https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.ps1 | iex

# Or download and run
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.ps1" -OutFile "claude-shield.ps1"
.\claude-shield.ps1
```

## Usage

### Interactive Mode

```bash
./claude-shield.sh                    # Interactive menu
./claude-shield.sh --dry-run          # Simulate (no changes)
./claude-shield.sh --lang zh          # Force Chinese
```

### Non-Interactive Mode

```bash
./claude-shield.sh --level 1          # Reset device IDs only
./claude-shield.sh --level 1-3        # Levels 1-3 combined
./claude-shield.sh --level all        # Full reset (use with caution!)
./claude-shield.sh --status           # Show tracking data status
```

### CLI Reference

| Option | Description |
|--------|-------------|
| `-l, --lang zh\|en` | Language (default: auto-detect) |
| `-d, --dry-run` | Simulate without making changes |
| `-L, --level LEVEL` | Run specific level (1-5, 1-3, 1-5/all) |
| `-s, --status` | Show tracking data status |
| `-h, --help` | Show help |
| `-v, --version` | Show version |

## Cleanup Levels

| Level | What it does | Impact on you |
|-------|-------------|---------------|
| **1 - Reset Device IDs** | Removes userID, anonymousId, firstStartTime, claudeCodeFirstTokenDate | None - new IDs auto-generated |
| **2 - Clear Telemetry** | Deletes telemetry/, statsig/, stats-cache.json | None |
| **3 - Clear Sessions** | Removes history, sessions, file edits, debug logs | Loses command history search |
| **4 - Clear OAuth** | Removes account linkage and credentials | Must re-login |
| **5 - Full Reset** | Deletes everything (backs up config first) | Fresh install state |

## What Claude Code Tracks

| Identifier | Persistence | Location |
|-----------|------------|----------|
| `userID` | Permanent | `~/.claude.json` |
| `anonymousId` | Permanent | `~/.claude.json` |
| `accountUuid` | Permanent (linked to account) | `~/.claude.json` |
| `emailAddress` | Permanent | `~/.claude.json` |
| `rh` (repo hash) | Per-repo | API request header |
| Statsig Stable ID | Permanent | `~/.claude/statsig/` |

**Data flows to:**
- **Anthropic 1P** → `/api/event_logging/batch` (full env data + auth)
- **Datadog** → `http-intake.logs.us5.datadoghq.com` (whitelisted events)

See [docs/TRACKING_DATA.md](docs/TRACKING_DATA.md) for full technical details.

## Prevent Future Tracking

Add to `~/.claude/settings.json`:

```json
{
  "env": {
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1"
  }
}
```

Or use third-party cloud backends (analysis code is completely skipped):

```bash
export CLAUDE_CODE_USE_BEDROCK=1    # AWS Bedrock
export CLAUDE_CODE_USE_VERTEX=1     # Google Vertex AI
```

## FAQ

See [docs/FAQ.md](docs/FAQ.md) for common questions.

## Disclaimer

This tool is for privacy-conscious users who want control over their local data. It is not affiliated with or endorsed by Anthropic. Use at your own risk.

All tracking data paths and field names documented in this project were obtained through reverse analysis of the Claude Code source code (2026-03-31 snapshot). This analysis was performed independently and is provided for educational and privacy-awareness purposes.

## License

[MIT](LICENSE)
