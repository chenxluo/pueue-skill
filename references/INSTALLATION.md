# Pueue 安装指南

本技能目录下提供自动安装脚本，推荐优先使用。仅在脚本无法工作（如网络限制、GitHub API rate limit）时，才手动安装。

## 推荐方式：自动安装脚本

### Windows

```powershell
# 在 PowerShell 7+ 中运行
.\scripts\install-pueue.ps1

# 自定义安装目录（不添加到 PATH）
.\scripts\install-pueue.ps1 -InstallDir "D:\tools" -NoPath
```

脚本会自动：
- 检测系统架构 (x86_64 / ARM64)
- 查询 GitHub API 获取最新 release
- 自动匹配正确文件名下载（裸二进制 `.exe`）
- 添加到用户 PATH

### Linux / macOS

```bash
# 下载并运行脚本
curl -fsSL https://raw.githubusercontent.com/Nukesor/pueue/main/scripts/install-pueue.sh | bash

# 或本地运行
bash scripts/install-pueue.sh

# 自定义安装目录
INSTALL_DIR=/usr/local/bin bash scripts/install-pueue.sh
```

脚本会自动：
- 检测 OS (Linux/macOS/FreeBSD) 和架构
- 查询 GitHub API 获取最新 release
- 自动匹配正确文件名下载（裸二进制）
- 添加到 PATH (通过修改 `.bashrc` / `.zshrc`)

**脚本依赖：** `curl` 和 `unzip` (Linux 上通常已预装)

---

## 备选方式：包管理器

如果自动脚本因网络限制无法使用，优先尝试系统包管理器。

### Windows

| 包管理器 | 命令 |
|----------|------|
| winget | `winget install pueue` |
| chocolatey | `choco install pueue` |
| scoop | `scoop install pueue` |

### macOS

```bash
brew install pueue
```

### Linux

| 发行版 | 命令 |
|--------|------|
| Arch/Manjaro | `sudo pacman -S pueue` |
| Debian/Ubuntu | `sudo apt install pueue` |
| Fedora | `sudo dnf install pueue` |
| openSUSE | `sudo zypper install pueue` |
| Alpine | `apk add pueue` |
| NixOS | `nix-env -iA nixpkgs.pueue` |
| Gentoo | `emerge sys-process/pueue` |

检查更多发行版：https://repology.org/project/pueue/versions

---

## 备选方式：Cargo（需 Rust 工具链）

```bash
# 先安装 Rust: https://rustup.rs
cargo install --locked pueue
```

这会将 `pueue` 和 `pueued` 安装到 `~/.cargo/bin/`（默认已在 PATH 中）。

---

## 安装后验证与启动

```bash
# 验证
pueue --version
pueued --version

# 启动 daemon（后台模式）
pueued -d
```

**Windows 系统服务（可选，4.0+）：**
如果希望 pueued 作为系统服务自动启动（而非每次手动 `pueued -d`）：

```powershell
# 以管理员身份运行
pueued service install  # 安装服务并设为自动启动
pueued service start    # 启动服务
```

---

## 常见问题

### GitHub API rate limit

如果脚本报错 "API rate limit exceeded"，请等待几分钟重试，或使用包管理器/Cargo安装。

### Windows Defender 或杀毒软件拦截

预编译二进制可能被误报。添加例外或从包管理器安装。

### ARM 设备（如 Raspberry Pi）

脚本支持 `armv7` 和 `aarch64` 架构。如果 GitHub release 中没有对应资产，请使用 `cargo install`。

### 企业网络/代理

如果网络限制无法访问 GitHub，请使用：
1. 内部包管理器镜像
2. 手动下载后通过内部渠道传输
3. Cargo 配合内部 registry
