#!/usr/bin/env bash
# Opt-in: enables the repo's pre-commit secret scan (gitleaks).
# Usage: bash scripts/setup-hooks.sh
# Disable later with: git config --unset core.hooksPath

set -euo pipefail

VERSION="8.30.1"
REPO_ROOT="$(git rev-parse --show-toplevel)"
TOOLS_DIR="$REPO_ROOT/.tools/gitleaks"

uname_s="$(uname -s)"
uname_m="$(uname -m)"
case "$uname_s" in
    Darwin) os="darwin" ;;
    Linux)  os="linux" ;;
    MINGW*|MSYS*|CYGWIN*) os="windows" ;;
    *) echo "Unsupported OS: $uname_s" >&2; exit 1 ;;
esac
case "$uname_m" in
    x86_64|amd64) arch="x64" ;;
    arm64|aarch64) arch="arm64" ;;
    *) echo "Unsupported arch: $uname_m" >&2; exit 1 ;;
esac

declare -A SHA=(
    [darwin_arm64]="b40ab0ae55c505963e365f271a8d3846efbc170aa17f2607f13df610a9aeb6a5"
    [darwin_x64]="dfe101a4db2255fc85120ac7f3d25e4342c3c20cf749f2c20a18081af1952709"
    [linux_arm64]="e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080"
    [linux_x64]="551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb"
    [windows_arm64]="b95f5e4f5c425cedca7ee203d9afd29597e692c4924a12ed42f970537c72cc0f"
    [windows_x64]="d29144deff3a68aa93ced33dddf84b7fdc26070add4aa0f4513094c8332afc4e"
)

key="${os}_${arch}"
expected_sha="${SHA[$key]:-}"
if [ -z "$expected_sha" ]; then
    echo "No checksum for $key" >&2; exit 1
fi

if [ "$os" = "windows" ]; then
    asset="gitleaks_${VERSION}_windows_${arch}.zip"
    bin_name="gitleaks.exe"
else
    asset="gitleaks_${VERSION}_${os}_${arch}.tar.gz"
    bin_name="gitleaks"
fi
bin_path="$TOOLS_DIR/$bin_name"

needs_download=1
if [ -x "$bin_path" ]; then
    current="$("$bin_path" version 2>/dev/null || true)"
    if [ "$current" = "$VERSION" ]; then needs_download=0; fi
fi

if [ "$needs_download" -eq 1 ]; then
    echo "Downloading gitleaks v$VERSION ($os/$arch)..."
    mkdir -p "$TOOLS_DIR"
    tmp="$(mktemp -d)"
    url="https://github.com/gitleaks/gitleaks/releases/download/v$VERSION/$asset"
    curl -sSL "$url" -o "$tmp/$asset"

    if command -v sha256sum >/dev/null 2>&1; then
        actual_sha="$(sha256sum "$tmp/$asset" | awk '{print $1}')"
    else
        actual_sha="$(shasum -a 256 "$tmp/$asset" | awk '{print $1}')"
    fi
    if [ "$actual_sha" != "$expected_sha" ]; then
        rm -rf "$tmp"
        echo "Checksum mismatch. Expected $expected_sha, got $actual_sha" >&2
        exit 1
    fi

    if [ "$os" = "windows" ]; then
        unzip -o "$tmp/$asset" -d "$TOOLS_DIR" >/dev/null
    else
        tar -xzf "$tmp/$asset" -C "$TOOLS_DIR"
    fi
    chmod +x "$bin_path"
    rm -rf "$tmp"
    echo "Installed gitleaks to $bin_path"
else
    echo "gitleaks v$VERSION already installed."
fi

git config core.hooksPath .githooks
echo "Hook path set to .githooks"
echo ""
echo "Done. Pre-commit secret scan is now active."
echo "To disable: git config --unset core.hooksPath"
echo "To bypass one commit: git commit --no-verify"
