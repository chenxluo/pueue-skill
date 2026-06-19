---
name: pueue-task-runner
description: 基于 pueue 的异步/后台命令执行管理。用于长时间运行的任务（如批量API调用、数据处理、训练脚本等），确保任务不受终端关闭或agent会话结束影响。触发词：后台任务、异步执行、长时间命令、background task、pueue、任务队列、并行执行、batch job、安装 pueue、如何安装 pueue。当需要执行耗时较长（分钟/小时/天级别）的命令、需要将命令与当前终端会话解耦、或需要安装 pueue 时使用此 skill。
---

# Pueue 异步任务执行器

基于 [pueue](https://github.com/Nukesor/pueue) 为 agent 提供后台/异步命令执行能力。
任务由 `pueued` 守护进程管理，与终端和 agent 会话完全解耦，支持 24h+ 长时间运行。

## 安装

如果 pueue 尚未安装，先检测：

```bash
pueue --version
pueued --version
```

如果任一命令失败，说明未安装。阅读 [references/INSTALLATION.md](references/INSTALLATION.md) 获取完整安装指引。

**快速安装（推荐）：**

```powershell
# Windows (PowerShell 7+)
.\scripts\install-pueue.ps1
```

```bash
# Linux / macOS
bash scripts/install-pueue.sh
```

安装完成后启动 daemon：

```bash
pueued -d
```

## 前置检查：每次会话开始时执行

```bash
pueue status
```

如果报错 "Couldn't find a configuration file"，说明 daemon 未运行，启动它：

```bash
pueued -d
```

如果已经有已完成/失败的后台任务，检查并处理它们的结果，然后再继续工作。

## 核心命令速查

### 提交任务

```bash
pueue add --label "描述性标签" -- 'command here'
```

**必须始终使用 `--label`** 加上描述性标签，这是 agent 跨会话识别任务的唯一手段。
标签命名建议：`{项目/类别}-{简述}-{日期}`，例如 `api-batch-users-0401`。

常用选项：

| 选项 | 用途 |
|------|------|
| `--label "xxx"` | 任务标签（强烈建议每次必带） |
| `-w /path/to/dir` | 指定工作目录 |
| `-g group_name` | 指定任务分组 |
| `--stashed` | 提交但不立即执行（稍后 `pueue enqueue ID`） |
| `--after 1 2 3` | 依赖指定任务成功完成后才执行 |
| `-i, --immediate` | 立即强制执行（忽略并行数限制） |
| `-d "2h"` / `-d "2025-04-02 08:00"` | 延迟执行 |
| `-o 5` | 优先级（数字越大越优先） |
| `-p` | 仅返回 task id（适合脚本中使用） |

**Windows 注意事项：**
- pueue 使用 `cmd.exe` 执行命令，如需 PowerShell 语法请显式包裹：
  ```bash
  pueue add --label "xxx" -- 'powershell -Command "Get-ChildItem | Where-Object { $_.Length -gt 1MB }"'
  ```
- 命令中包含特殊字符时，务必用引号包裹整条命令并使用 `--` 分隔：
  ```bash
  pueue add --label "xxx" -- 'echo hello && echo world'
  ```
- Windows 上输出可能包含 `Active code page: 65001` 前缀行，这是 cmd.exe 的正常行为，解析输出时忽略即可

### 查询状态

```bash
pueue status                              # 人类可读的表格
pueue status --json                       # JSON（适合 agent 解析）
pueue status "status=running"             # 过滤：正在运行的任务
pueue status "status=success"             # 过滤：已成功的任务
pueue status "label%=api"                 # 过滤：标签包含 "api"
pueue status "status=failed"              # 过滤：失败的任务
pueue status -g mygroup                   # 按分组过滤
```

过滤语法：`[column] [op] [value]`，支持 `=` `!=` `<` `>` `%=`（包含）。
状态值：`queued` `stashed` `paused` `running` `success` `failed`。

### 获取任务输出

```bash
pueue log 5                               # 查看任务 5 的最近输出
pueue log 5 --full                        # 查看任务 5 的完整输出
pueue log 5 --json                        # JSON 格式（含 task 元信息 + output）
pueue log 5 -l 50                         # 最近 50 行
pueue follow 5                            # 实时跟踪输出（类似 tail -f）
pueue follow 5 -l 20                      # 先显示最近 20 行再跟踪
```

### 任务控制

```bash
pueue pause 5                             # 暂停任务 5
pueue start 5                             # 恢复任务 5
pueue kill 5                              # 终止任务 5
pueue restart 5                           # 重新执行任务 5（创建新任务）
pueue restart -i 5                        # 原地重启（保留日志覆盖）
pueue restart -a                          # 重启所有失败任务
pueue remove 5                            # 移除已完成/已终止的任务 5
pueue clean                               # 清除所有已完成任务
pueue clean -s                            # 仅清除成功的任务
```

### 等待任务

```bash
pueue wait 5                              # 阻塞等待任务 5 完成
pueue wait 5 6 7                          # 等待多个任务
pueue wait -g mygroup                     # 等待整个分组完成
pueue wait -a                             # 等待所有任务完成
pueue wait -q 5                           # 静默等待（无输出）
```

### 分组管理

```bash
pueue group                               # 列出所有分组
pueue group add batch                     # 创建分组 "batch"
pueue group remove batch                  # 删除分组（任务移到 default）
pueue parallel 3                          # default 组允许 3 个并行
pueue parallel 5 -g batch                 # batch 组允许 5 个并行
pueue add -g batch --label "xxx" -- 'cmd' # 提交到指定分组
```

## 工作流模式

### 模式 1：提交长时间任务

适用于：批量 API 调用、数据处理、模型训练等。

```bash
# 1. 确保 daemon 运行
pueue status

# 2. 提交任务（务必带标签，指定工作目录）
pueue add --label "api-batch-users-0401" -w E:\project -- 'python batch_process.py --input users.csv'

# 3. 记下返回的 task id，agent 可选择：
#    a) 继续其他工作，稍后 pueue status 查看进度
#    b) 前台等待：pueue wait <id>
#    c) 实时跟踪输出：pueue follow <id>

# 4. 任务完成后查看结果
pueue log <id>
```

### 模式 2：带依赖的任务链

适用于：数据清洗 → 分析 → 生成报告 等流水线。

**关键：用 `--stashed` 先提交第一步防止立即执行，建完整个链后再 `enqueue` 启动。**
如果第一步不 stashed，可能在提交后续任务之前就已经完成，导致依赖链构建失败。

```bash
# 第一步用 --stashed 阻止立即执行，-p 仅返回 id
pueue add --label "step1-clean" --stashed -p -- 'python clean.py'
# 输出: 0

# 第二步依赖第一步
pueue add --label "step2-analyze" --after 0 -p -- 'python analyze.py'
# 输出: 1

# 第三步依赖第二步
pueue add --label "step3-report" --after 1 -- 'python report.py'

# 确认链已建好
pueue status

# 启动整条链：将第一步从 stashed 改为 queued
pueue enqueue 0

# 等待完成
pueue wait 2
```

### 模式 3：并行批量任务

适用于：需要对多个文件/参数执行相同操作。

```bash
# 创建专用分组并设置并行数
pueue group add batch-api
pueue parallel 5 -g batch-api

# 批量提交（建议带 -w 指定工作目录）
pueue add -g batch-api --label "api-user-001" -w E:\project -- 'python call_api.py --id 001'
pueue add -g batch-api --label "api-user-002" -w E:\project -- 'python call_api.py --id 002'
pueue add -g batch-api --label "api-user-003" -w E:\project -- 'python call_api.py --id 003'
# ... 最多 5 个同时运行

# 等待整组完成
pueue wait -g batch-api

# 批处理结束后，清理任务并移除分组
pueue clean
pueue group remove batch-api
```

### 模式 4：会话恢复

当 agent 开始新会话时，应首先执行恢复检查：

```bash
# 1. 用 human-readable 表格快速扫描（比 --json 更简洁）
pueue status
```

根据扫描结果分类处理：

| 任务状态 | 处理方式 |
|----------|----------|
| **Running** | `pueue follow <id> -l 30` 查看最新输出，决定是否继续等待 |
| **Success** | `pueue log <id>` 查看结果，处理后 `pueue clean` |
| **Failed** | `pueue log <id> --full` 查看完整错误，决定 `pueue restart -i <id>` 或修复 |
| **Stashed** | 判断意图：是需要执行的则 `pueue enqueue <id>`，过期的则 `pueue remove <id>` |
| **Queued** | 正常排队中，无需干预 |
| **Paused** | 按需 `pueue start <id>` 恢复 |

```bash
# 2. 处理完后清理已完成任务
pueue clean
```

**提示：** 优先用 `pueue status`（人类可读）快速扫描。需要程序化解析时再用 `pueue status --json`，
但注意 JSON 输出包含完整环境变量快照，数据量较大。

## JSON 输出结构

`pueue status --json` 返回格式：

```json
{
  "tasks": {
    "0": {
      "id": 0,
      "command": "echo hello",
      "path": "E:\\project",
      "label": "test-task",
      "group": "default",
      "dependencies": [],
      "status": { "Done": { "result": "Success", "start": "...", "end": "..." } }
    }
  },
  "groups": { "default": { "status": "Running", "parallel_tasks": 1 } }
}
```

`pueue log <id> --json` 返回格式：

```json
{
  "0": {
    "task": { "id": 0, "command": "...", "label": "...", "status": { "Done": { "result": "Success" } } },
    "output": "完整输出文本\n..."
  }
}
```

任务状态 JSON 结构：
- 排队中：`"status": "Queued"`
- 已暂存：`"status": { "Stashed": { "enqueue_at": null } }`
- 运行中：`"status": "Running"`
- 已暂停：`"status": "Paused"`
- 已完成：`"status": { "Done": { "result": "Success" } }`
- 失败：`"status": { "Done": { "result": "Failed" } }`
- 被杀：`"status": { "Done": { "result": "Killed" } }`

## 注意事项

1. **标签是必须的** — 没有标签的任务对 agent 来说是不可识别的黑盒
2. **命令用引号包裹 + `--` 分隔** — 防止 shell 特殊字符被错误解析
3. **Windows 上默认使用 cmd** — 如需 PowerShell 特性请显式 `powershell -Command "..."`
4. **环境变量会被快照** — `pueue add` 时会复制当前环境变量到任务中（JSON 查询时 `envs` 字段数据量很大，优先用 human-readable 模式）
5. **日志持久化** — 任务输出保存在磁盘，daemon 重启后日志仍在
6. **pueue wait 会阻塞** — 只在确定要前台等待时使用，否则用 `pueue status` 轮询
7. **构建依赖链时先 stashed 再 enqueue** — 避免首步任务在链未建完时已完成（见模式 2）
8. **避免命令中含 `&`** — 单个 `&` 会使进程后台化，导致 pueue 任务立即结束。如需重定向 stderr 用 `2>&1` 而非 `&>`
9. **交互式输入** — 如果任务等待用户确认（如包管理器 `y/n`），用 `pueue send "y\n"` 发送输入，或给命令加 `--yes` 标志

## 补充功能

### 分组暂停/恢复

```bash
pueue pause -g batch-api      # 暂停整个分组（不启动新任务，已运行的继续）
pueue start -g batch-api      # 恢复分组
```

### 失败时自动暂停同组任务

在 `pueue.yml` 的 `daemon` 部分设置：
```yaml
daemon:
  pause_group_on_failure: true   # 某任务失败时暂停同组其他排队任务
  pause_all_on_failure: true     # 某任务失败时暂停所有组（慎用）
```

### pueue 别名

在 `pueue.yml` 同级目录创建 `pueue_aliases.yml`：
```yaml
rsync: 'rsync --recursive --partial --perms --progress'
```
提交任务时第一个词会被检查并替换。

### 自定义 Shell

默认 pueue 用 `sh -c` 执行任务。在 `pueue.yml` 中可改为其他 shell：
```yaml
daemon:
  shell_command: ["pwsh", "-c", "{{ pueue_command_string }}"]
```
修改后需重启 daemon。

## 完整参考文档

以下 wiki 文档已下载到本地 `pueue.wiki/` 目录，遇到复杂场景或需要深入了解时可查阅：

| 文件 | 何时查阅 |
|------|----------|
| [Configuration](pueue.wiki/Configuration.md) | 修改配置文件、设置回调、自定义 shell、多 profile 配置 |
| [Common Pitfalls](pueue.wiki/Common-Pitfalls-and-Debugging.md) | 命令行为异常、输出格式异常、进程等待输入、Windows quirks |
| [Groups](pueue.wiki/Groups.md) | 分组管理、分组级并行控制、分组暂停/恢复 |
| [Advanced Usage](pueue.wiki/Advanced-usage.md) | 回调配置、别名、JSON 高级用法、日志路径 |
| [Get Started](pueue.wiki/Get-started.md) | 初次安装、daemon 启动方式、shell 转义详解 |
| [FAQ](pueue.wiki/FAQ.md) | 适用场景、与 tmux/screen 对比 |
| [Connect to Remote](pueue.wiki/Connect-to-remote.md) | 远程连接 daemon、TLS 配置、SSH 转发 |
