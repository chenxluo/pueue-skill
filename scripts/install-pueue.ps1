#!/usr/bin/env pwsh
<#
.SYNOPSIS
    自动安装最新版 pueue (Windows)
.DESCRIPTION
    从 GitHub releases 动态获取最新版本，自动检测架构，下载 pueue.exe + pueued.exe。
    默认安装到 $env:LOCALAPPDATA\Programs\pueue，并添加到用户 PATH。
.PARAMETER InstallDir
    安装目录，默认: $env:LOCALAPPDATA\Programs\pueue
.PARAMETER AddToPath
    是否添加到 PATH，默认: true
#>
param(
    [string]$InstallDir = "$env:LOCALAPPDATA\Programs\pueue",
    [switch]$NoPath
)

$ErrorActionPreference = "Stop"

# 颜色输出
function Write-Info($msg) { Write-Host "[INFO] $msg" -ForegroundColor Cyan }
function Write-Success($msg) { Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Error($msg) { Write-Host "[ERR] $msg" -ForegroundColor Red }

# 1. 检测架构
$arch = switch ($env:PROCESSOR_ARCHITECTURE) {
    "AMD64" { "x86_64" }
    "ARM64" { "aarch64" }
    default { Write-Error "不支持的架构: $env:PROCESSOR_ARCHITECTURE"; exit 1 }
}
Write-Info "检测到架构: $arch"

# 2. 获取最新 release
Write-Info "查询 GitHub 最新 release..."
try {
    $release = Invoke-RestMethod -Uri "https://api.github.com/repos/Nukesor/pueue/releases/latest" `
        -Headers @{ "User-Agent" = "pueue-installer" } -TimeoutSec 30
    $tag = $release.tag_name
    Write-Info "最新版本: $tag"
} catch {
    Write-Error "无法获取 GitHub release 信息: $_"
    Write-Error "请检查网络连接或手动从 https://github.com/Nukesor/pueue/releases 下载"
    exit 1
}

# 3. 匹配 asset
$suffix = "pc-windows-msvc.exe"
$clientAsset = $release.assets | Where-Object { $_.name -eq "pueue-$arch-$suffix" } | Select-Object -First 1
$daemonAsset = $release.assets | Where-Object { $_.name -eq "pueued-$arch-$suffix" } | Select-Object -First 1

if (-not $clientAsset -or -not $daemonAsset) {
    Write-Error "未找到对应架构 ($arch) 的预编译二进制"
    Write-Error "可用资产: $($release.assets.name -join ', ')"
    Write-Error "请手动从 https://github.com/Nukesor/pueue/releases/tag/$tag 下载"
    exit 1
}

# 4. 创建安装目录
if (-not (Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    Write-Info "创建目录: $InstallDir"
}

# 5. 下载
Write-Info "下载 pueue.exe..."
Invoke-WebRequest -Uri $clientAsset.browser_download_url -OutFile "$InstallDir\pueue.exe" -UseBasicParsing
Write-Success "pueue.exe 下载完成"

Write-Info "下载 pueued.exe..."
Invoke-WebRequest -Uri $daemonAsset.browser_download_url -OutFile "$InstallDir\pueued.exe" -UseBasicParsing
Write-Success "pueued.exe 下载完成"

# 6. 添加到 PATH
if (-not $NoPath) {
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$InstallDir*") {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;$InstallDir", "User")
        Write-Success "已将 $InstallDir 添加到用户 PATH"
        Write-Host "   请重新打开终端以使 PATH 更改生效" -ForegroundColor Yellow
    } else {
        Write-Info "$InstallDir 已在 PATH 中"
    }
}

# 7. 验证
Write-Info "验证安装..."
& "$InstallDir\pueue.exe" --version
& "$InstallDir\pueued.exe" --version

Write-Success "pueue 安装完成！"
Write-Host "   安装路径: $InstallDir" -ForegroundColor Gray
Write-Host "   启动 daemon: pueued -d" -ForegroundColor Gray
