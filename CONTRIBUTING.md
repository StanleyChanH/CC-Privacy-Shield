# Contributing to CC-Privacy-Shield / 贡献指南

Thank you for your interest in contributing to CC-Privacy-Shield! / 感谢你对 CC-Privacy-Shield 的贡献！

## How to Contribute / 如何贡献

### Report Issues / 报告问题

- **English**: Open a [GitHub Issue](../../issues) with a clear description, your OS version, and steps to reproduce.
- **中文**: 在 [GitHub Issue](../../issues) 中描述问题，附上操作系统版本和复现步骤。

### Submit Changes / 提交修改

1. Fork the repository / Fork 仓库
2. Create a feature branch / 创建功能分支: `git checkout -b feature/my-feature`
3. Test your changes / 测试你的修改
4. Commit with clear messages / 使用清晰的提交信息
5. Open a Pull Request / 提交 Pull Request

### Code Style / 代码风格

- **Bash**: Follow [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html), use `shellcheck`
- **PowerShell**: Follow [PoshCode Style Guide](https://github.com/PoshCode/PowerShellPracticeAndStyle)
- Keep both scripts (`.sh` and `.ps1`) feature-parity / 保持两个脚本的功能一致

### Adding Translations / 添加翻译

The scripts use a key-value translation system. To add a new language:

1. Add a new translation function/block in both scripts
2. Update the `--lang` parameter handling
3. Update README files

### Testing / 测试

Always test with `--dry-run` first. Verify on both platforms if possible.

---

By contributing, you agree that your contributions will be licensed under the MIT License.
