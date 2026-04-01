<div align="center">
  <img src="banner.png" alt="CC-Privacy-Shield" width="720">
</div>

# CC-Privacy-Shield

> Claude Code 追踪数据清除工具 —— 交互式分级清除、中英双语支持、模拟运行模式。

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: Linux | Windows](https://img.shields.io/badge/Platform-Linux%20%7C%20Windows-blue.svg)]()
[![Shell: Bash & PowerShell](https://img.shields.io/badge/Shell-Bash%20%26%20PowerShell-green.svg)]()

## 为什么需要这个工具？

Claude Code 会收集追踪数据，包括设备 ID、使用分析、会话历史和 OAuth 凭据。这些数据跨会话持久保存，并发送到 Anthropic 服务器。CC-Privacy-Shield 让你掌控自己机器上保留哪些数据。

> **本项目基于 Claude Code 源码逆向分析工程**（2026-03-31 泄露快照，约 512K 行 TypeScript）。
> 所有文件路径、字段名和数据流向均从源码中确认。

## 功能特性

- **5 级清除** — 从轻量 ID 重置到完全核弹级清除
- **交互式终端菜单** — 清晰的视觉反馈和确认提示
- **模拟运行** — 预览将要删除的内容，不实际修改
- **中英双语** — 自动检测系统语言
- **自动备份** — 破坏性操作前自动备份配置
- **状态检查** — 查看追踪数据的存在情况和大小
- **自动清理** — 设置每日定时清理（cron/任务计划程序）
- **跨平台** — Bash（Linux）+ PowerShell（Windows）

## 快速开始

### Linux

```bash
# 一键运行
curl -fsSL https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.sh | bash

# 或下载后运行
curl -fsSL https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.sh -o claude-shield.sh
chmod +x claude-shield.sh
./claude-shield.sh
```

### Windows (PowerShell)

```powershell
# 一键运行
irm https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.ps1 | iex

# 或下载后运行
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main/claude-shield.ps1" -OutFile "claude-shield.ps1"
.\claude-shield.ps1
```

## 使用方法

### 交互模式

```bash
./claude-shield.sh                    # 交互菜单
./claude-shield.sh --dry-run          # 模拟运行（不修改）
./claude-shield.sh --lang zh          # 强制中文
```

### 非交互模式

```bash
./claude-shield.sh --level 1          # 仅重置设备 ID
./claude-shield.sh --level 1-3        # 执行 1-3 级
./claude-shield.sh --level all        # 完全重置（谨慎使用！）
./claude-shield.sh --status           # 查看追踪数据状态
```

### 命令行参数

| 参数 | 说明 |
|------|------|
| `-l, --lang zh\|en` | 语言（默认自动检测） |
| `-d, --dry-run` | 模拟运行，不实际修改 |
| `-L, --level LEVEL` | 执行指定级别（1-5, 1-3, 1-5/all） |
| `-s, --status` | 显示追踪数据状态 |
| `-h, --help` | 显示帮助 |
| `-v, --version` | 显示版本 |

## 清除级别

| 级别 | 操作内容 | 对你的影响 |
|------|---------|-----------|
| **第一级 - 重置设备标识** | 删除 userID, anonymousId, firstStartTime, claudeCodeFirstTokenDate | 无感知，自动生成新 ID |
| **第二级 - 清除遥测数据** | 删除 telemetry/, statsig/, stats-cache.json | 无感知 |
| **第三级 - 清除会话历史** | 删除历史记录、会话、文件编辑、调试日志 | 丢失命令历史搜索 |
| **第四级 - 清除 OAuth 关联** | 删除账号关联和凭据 | 需要重新登录 |
| **第五级 - 完全重置** | 删除所有内容（先备份配置） | 等同全新安装 |

## Claude Code 追踪了什么

| 标识符 | 持久性 | 存储位置 |
|--------|--------|---------|
| `userID` | 永久 | `~/.claude.json` |
| `anonymousId` | 永久 | `~/.claude.json` |
| `accountUuid` | 永久（绑定账号） | `~/.claude.json` |
| `emailAddress` | 永久 | `~/.claude.json` |
| `rh`（仓库哈希） | 按仓库 | API 请求 Header |
| Statsig Stable ID | 永久 | `~/.claude/statsig/` |

**数据流向：**
- **Anthropic 1P** → `/api/event_logging/batch`（完整环境数据 + 认证信息）
- **Datadog** → `http-intake.logs.us5.datadoghq.com`（白名单事件）

详见 [docs/TRACKING_DATA.md](docs/TRACKING_DATA.md)。

## 防止未来追踪

在 `~/.claude/settings.json` 中添加：

```json
{
  "env": {
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1"
  }
}
```

或使用第三方云后端（分析代码完全跳过）：

```bash
export CLAUDE_CODE_USE_BEDROCK=1    # AWS Bedrock
export CLAUDE_CODE_USE_VERTEX=1     # Google Vertex AI
```

## 常见问题

详见 [docs/FAQ.md](docs/FAQ.md)。

## 免责声明

本工具面向注重隐私、希望掌控本地数据的用户。与 Anthropic 无关联。使用风险自负。

本项目中所有追踪数据路径和字段名均通过 Claude Code 源码逆向分析（2026-03-31 快照）获得。此分析为独立完成，仅用于教育和隐私意识提升目的。

## 许可证

[MIT](LICENSE)
