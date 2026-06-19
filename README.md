# Pueue Task Runner Skill

基于 [pueue](https://github.com/Nukesor/pueue) 的异步/后台命令执行管理 skill，适用于 [opencode](https://opencode.ai) 或兼容的 AI agent。

## 安装

### 方式 1：Clone 源码（推荐）

```bash
# Linux / macOS
git clone https://github.com/chenxluo/pueue-skill ~/.config/opencode/skills/pueue-task-runner

# Windows (PowerShell)
git clone https://github.com/chenxluo/pueue-skill "$env:USERPROFILE\.config\opencode\skills\pueue-task-runner"
```

### 方式 2：下载 .skill 打包文件

从 [Releases](../../releases/latest) 下载 `pueue-task-runner.skill`，然后用 opencode 安装。

## 前置依赖

需要先安装 pueue 本身。详见 [references/INSTALLATION.md](references/INSTALLATION.md) 或使用内置脚本：

```bash
# Linux / macOS
bash scripts/install-pueue.sh

# Windows
powershell -ExecutionPolicy Bypass -File scripts\install-pueue.ps1
```

## 功能

- 后台/异步命令执行，不受终端关闭影响
- 任务队列、并行控制、依赖链
- 会话恢复（agent 重启后自动发现遗留任务）
- 支持 Windows / macOS / Linux

详见 [SKILL.md](SKILL.md)。
