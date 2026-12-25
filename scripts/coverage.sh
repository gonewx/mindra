#!/bin/bash
# 运行全部测试并统计行覆盖率：./scripts/coverage.sh [最低百分比]
#
# Flutter 只统计被测试加载过的文件，数字会虚高。这里临时生成一个引用
# lib/ 下所有文件的测试，让没有测试的代码也计入总数。

set -euo pipefail
cd "$(dirname "$0")/.."

threshold="${1:-0}"
all_files="test/zz_all_files_coverage_test.dart"
trap 'rm -f "$all_files"' EXIT

{
    echo "// ignore_for_file: unused_import"
    find lib -name '*.dart' | sort | while IFS= read -r file; do
        # part 文件不能单独引用
        grep -q '^part of ' "$file" || echo "import 'package:mindra/${file#lib/}';"
    done
    echo "void main() {}"
} > "$all_files"

rm -f coverage/lcov.info
flutter test --coverage --reporter=compact

if [ ! -s coverage/lcov.info ]; then
    echo "没有生成覆盖率数据" >&2
    exit 1
fi
awk -F: -v min="$threshold" '
    /^LF:/ { total += $2 }
    /^LH:/ { hit += $2 }
    END {
        if (total == 0) { print "覆盖率数据为空"; exit 1 }
        percent = hit * 100 / total
        printf "行覆盖率: %.1f%% (%d/%d)，最低要求 %s%%\n", percent, hit, total, min
        if (percent < min) { print "覆盖率低于要求"; exit 1 }
    }' coverage/lcov.info
