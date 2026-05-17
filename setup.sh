#!/bin/bash
# ============================================================================
# 摄影助手 — 项目初始化脚本
#
# 用法：
#   chmod +x setup.sh
#   ./setup.sh
#
# 前提：已安装 Flutter SDK (>= 3.6)，且 flutter 命令在 PATH 中。
# ============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_NAME="photo_assist"

echo "📱 创建 Flutter 项目 $PROJECT_NAME ..."

# 1. 用 flutter create 生成 platform 模板文件（android/、ios/ 等）
cd /tmp
flutter create --org com.example "$PROJECT_NAME" --platforms android,ios
CREATED_DIR="/tmp/$PROJECT_NAME"

# 2. 将自定义 Dart 源码复制到生成的项目中
echo "📁 复制自定义源码 ..."
cp -f "$SCRIPT_DIR/pubspec.yaml"           "$CREATED_DIR/pubspec.yaml"
cp -f "$SCRIPT_DIR/analysis_options.yaml"  "$CREATED_DIR/analysis_options.yaml"
cp -f "$SCRIPT_DIR/lib/main.dart"           "$CREATED_DIR/lib/main.dart"
cp -rf "$SCRIPT_DIR/lib/analyzers"          "$CREATED_DIR/lib/"
cp -rf "$SCRIPT_DIR/lib/screens"            "$CREATED_DIR/lib/"
cp -rf "$SCRIPT_DIR/lib/widgets"            "$CREATED_DIR/lib/"
cp -f "$SCRIPT_DIR/test/widget_test.dart"   "$CREATED_DIR/test/widget_test.dart"
cp -f "$SCRIPT_DIR/README.md"              "$CREATED_DIR/README.md"

# 3. 安装依赖
echo "📦 安装依赖 ..."
cd "$CREATED_DIR"
flutter pub get

# 4. 复制到用户指定的输出目录
echo "📋 复制到目标目录 ..."
cp -r "$CREATED_DIR"/* "$SCRIPT_DIR/"

echo "✅ 完成！项目位于：$SCRIPT_DIR"
echo "   cd $SCRIPT_DIR"
echo "   flutter run"
