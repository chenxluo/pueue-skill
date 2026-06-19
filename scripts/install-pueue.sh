#!/usr/bin/env bash
set -euo pipefail

# 自动安装最新版 pueue (Linux/macOS)
# 从 GitHub releases 动态获取，自动检测 OS 和架构

INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"
ADD_TO_PATH="${ADD_TO_PATH:-true}"

info() { echo "[INFO] $*"; }
ok() { echo "[OK] $*"; }
err() { echo "[ERR] $*" >&2; }

# 1. 检测 OS
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
case "$OS" in
    linux)   OS_TARGET="unknown-linux-musl" ;;
    darwin)  OS_TARGET="apple-darwin" ;;
    freebsd) OS_TARGET="unknown-freebsd" ;;
    *)       err "不支持的操作系统: $OS"; exit 1 ;;
esac

# 2. 检测架构
ARCH=$(uname -m)
case "$ARCH" in
    x86_64|amd64)  ARCH="x86_64" ;;
    aarch64|arm64) ARCH="aarch64" ;;
    armv7l)        ARCH="armv7" ;;
    armv6l)        ARCH="arm" ;;
    *)             err "不支持的架构: $ARCH"; exit 1 ;;
esac

info "检测到: $OS / $ARCH"

# 3. 获取最新 release
info "查询 GitHub 最新 release..."
RELEASE_JSON=$(curl -fsSL -H "User-Agent: pueue-installer" \
    --connect-timeout 10 --max-time 30 \
    "https://api.github.com/repos/Nukesor/pueue/releases/latest" 2>&1) || {
    err "无法获取 GitHub release 信息"
    err "请检查网络连接或手动从 https://github.com/Nukesor/pueue/releases 下载"
    exit 1
}

TAG=$(echo "$RELEASE_JSON" | grep '"tag_name"' | head -1 | sed 's/.*"\([^"]*\)".*/\1/')
info "最新版本: $TAG"

# 4. 构建目标文件名
CLIENT_NAME="pueue-${ARCH}-${OS_TARGET}"
DAEMON_NAME="pueued-${ARCH}-${OS_TARGET}"

# 5. 从 release JSON 中提取下载 URL
get_asset_url() {
    local name="$1"
    echo "$RELEASE_JSON" | grep -A 5 "\"name\": \"$name\"" | grep '"browser_download_url"' | head -1 | sed 's/.*"\(https[^"]*\)".*/\1/'
}

CLIENT_URL=$(get_asset_url "$CLIENT_NAME")
DAEMON_URL=$(get_asset_url "$DAEMON_NAME")

if [ -z "$CLIENT_URL" ] || [ -z "$DAEMON_URL" ]; then
    err "未找到对应平台 ($ARCH-$OS_TARGET) 的预编译二进制"
    err "可用资产列表:"
    echo "$RELEASE_JSON" | grep '"name"' | sed 's/.*"name": "\([^"]*\)".*/  - \1/' | sort -u >&2
    err "请手动从 https://github.com/Nukesor/pueue/releases/tag/$TAG 下载"
    exit 1
fi

# 6. 创建安装目录
mkdir -p "$INSTALL_DIR"
info "安装目录: $INSTALL_DIR"

# 7. 下载
download() {
    local url="$1" out="$2"
    info "下载 $(basename "$out")..."
    curl -fsSL --connect-timeout 10 --max-time 120 "$url" -o "$out" || {
        err "下载失败: $url"
        exit 1
    }
    chmod +x "$out"
    ok "$(basename "$out") 下载完成"
}

download "$CLIENT_URL" "$INSTALL_DIR/pueue"
download "$DAEMON_URL" "$INSTALL_DIR/pueued"

# 8. 添加到 PATH
if [ "$ADD_TO_PATH" = "true" ] && [ "$INSTALL_DIR" != "/usr/local/bin" ]; then
    case ":${PATH}:" in
        *:"$INSTALL_DIR":*)
            info "$INSTALL_DIR 已在 PATH 中"
            ;;
        *)
            SHELL_RC=""
            if [ -n "${ZSH_VERSION:-}" ]; then
                SHELL_RC="$HOME/.zshrc"
            elif [ -n "${BASH_VERSION:-}" ]; then
                SHELL_RC="$HOME/.bashrc"
            fi
            
            if [ -n "$SHELL_RC" ] && [ -f "$SHELL_RC" ]; then
                echo "export PATH=\"$INSTALL_DIR:\$PATH\"" >> "$SHELL_RC"
                ok "已将 $INSTALL_DIR 添加到 PATH ($SHELL_RC)"
                info "请运行: source $SHELL_RC"
            else
                info "请将以下行添加到 shell 配置文件:"
                echo "   export PATH=\"$INSTALL_DIR:\$PATH\""
            fi
            ;;
    esac
fi

# 9. 验证
info "验证安装..."
"$INSTALL_DIR/pueue" --version
"$INSTALL_DIR/pueued" --version

ok "pueue 安装完成！"
echo "   安装路径: $INSTALL_DIR"
echo "   启动 daemon: pueued -d"
