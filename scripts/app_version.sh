#!/bin/bash
# 输出本次构建使用的版本名（例如 1.0.1），供各平台构建脚本传给 --build-name。
#
# 以最近的 git 标签为准。应用商店里已有 1.0.0（记在 pubspec.yaml），而早期标签
# 只到 v0.5.8，商店版本不能倒退，所以标签较小时用 pubspec 里的版本。
# 没有 git 的环境（iOS 编译机）由调用方用 MINDRA_BUILD_NAME 传入。

set -euo pipefail
cd "$(dirname "$0")/.."

if [ -n "${MINDRA_BUILD_NAME:-}" ]; then
    echo "$MINDRA_BUILD_NAME"
    exit 0
fi

pubspec=$(sed -n 's/^version: *//p' pubspec.yaml | cut -d'+' -f1 | tr -d '[:space:]')
tag=$(git tag -l 'v[0-9]*.[0-9]*.[0-9]*' --merged HEAD --sort=-v:refname 2>/dev/null | head -n 1 || true)
version=$(printf '%s\n%s\n' "$pubspec" "${tag#v}" | sort -V | tail -n 1)

if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "无法确定版本号（pubspec: '$pubspec'，标签: '$tag'）" >&2
    exit 1
fi
echo "$version"
