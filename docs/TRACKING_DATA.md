# Claude Code Tracking Data - Technical Reference

> Based on reverse analysis of Claude Code source code (2026-03-31 leak snapshot, 512K lines TypeScript).

## Overview

Claude Code does **not** collect hardware fingerprints (no MAC address, CPU model, memory size, GPU info). Instead, it uses software-based tracking identifiers.

## Tracking Identifiers

| Identifier | Persistence | Storage Location | Description |
|-----------|------------|-----------------|-------------|
| `userID` | Permanent (until manual delete) | `~/.claude.json` | Random 64-bit hex string; primary cross-session tracking key |
| `anonymousId` | Permanent | `~/.claude.json` | Format `claudecode.v1.<uuid>`; backup tracking ID |
| `accountUuid` | Permanent (bound to account) | `~/.claude.json` → `oauthAccount` | Directly linked to identity after OAuth login |
| `emailAddress` | Permanent | `~/.claude.json` → `oauthAccount` | Login email |
| `rh` (repo hash) | Per-repo | API request header | SHA256 first 16 chars of git remote URL |
| Statsig Stable ID | Permanent | `~/.claude/statsig/` | Feature flag system device identifier |

## Data Flow

```
Local Machine                          Remote Servers
─────────────                          ──────────────
~/.claude.json  ──────────────────►  Anthropic 1P
  (userID, anonymousId,                /api/event_logging/batch
   oauthAccount, env info)             (full env data + auth)

~/.claude/telemetry/  ─────────────►  Datadog
  (analytics events JSON)              http-intake.logs.us5.datadoghq.com
                                        (whitelisted events, desensitized)

~/.claude/statsig/  ───────────────►  Statsig
  (stable_id, feature cache)           Feature flag polling

Optional: OTLP → User-configured endpoint (disabled by default)
```

## File Reference

| File/Directory | Tracking Data |
|---------------|--------------|
| `~/.claude.json` | userID, anonymousId, oauthAccount, first use timestamp, GitHub repo mapping |
| `~/.claude/telemetry/` | Unreported 1P analytics events (JSON, full EnvContext) |
| `~/.claude/statsig/` | Statsig stable_id, feature flag cache |
| `~/.claude/stats-cache.json` | Statistics cache |
| `~/.claude/history.jsonl` | Complete command history (every prompt you typed) |
| `~/.claude/sessions/` | Session metadata |
| `~/.claude/paste-cache/` | Paste content hash address cache |
| `~/.claude/file-history/` | File modifications made by Claude |
| `~/.claude/debug/` | Debug logs |
| `~/.claude/shell-snapshots/` | Shell environment snapshots |
| macOS Keychain → `claude-code` | OAuth access/refresh token |
| Windows Credential Manager | OAuth credentials |

## Key Configuration Fields

Fields in `~/.claude.json` related to tracking:

```jsonc
{
  // Tracking identifiers
  "userID": "a1b2c3d4e5f6...",           // 64-bit hex
  "anonymousId": "claudecode.v1.<uuid>",
  "firstStartTime": "2026-01-01T00:00:00Z",
  "claudeCodeFirstTokenDate": "2026-01-01T00:00:00Z",

  // Account linkage
  "oauthAccount": {
    "accountUuid": "...",
    "emailAddress": "user@example.com"
  },

  // Caches
  "s1mAccessCache": {...},
  "groveConfigCache": {...},
  "passesEligibilityCache": {...},
  "clientDataCache": {...},
  "githubRepoPaths": {...}
}
```

## Disabling Tracking

### Method 1: Environment Variable

```json
// ~/.claude/settings.json
{
  "env": {
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1"
  }
}
```

Disables: analytics reporting, GrowthBook feature flag fetching, quota pre-check.

### Method 2: Third-party Cloud Backend

When using Bedrock or Vertex, `isAnalyticsDisabled()` returns `true`, completely skipping all analytics code:

```bash
export CLAUDE_CODE_USE_BEDROCK=1    # Requires AWS credentials
export CLAUDE_CODE_USE_VERTEX=1     # Requires GCP credentials
```
