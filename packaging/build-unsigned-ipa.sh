#!/usr/bin/env bash
# 在 macOS 上编译 Reloc 源码并打包为「未签名 IPA」
# 用法:  ./packaging/build-unsigned-ipa.sh
# 产物:  build/Reloc-unsigned.ipa
set -euo pipefail
cd "$(dirname "$0")/.."   # 切到工程根目录

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "错误: 未找到 xcodebuild，请在 macOS 上运行本脚本。" >&2
  exit 1
fi

echo "==> Xcode 版本:"; xcodebuild -version

# 1. 编译 Release (arm64, 不签名)
rm -rf build/DerivedData
xcodebuild \
  -project Reloc.xcodeproj \
  -scheme Reloc \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build

APP=build/DerivedData/Build/Products/Release-iphoneos/Reloc.app
[ -d "$APP" ] || { echo "错误: 未生成 $APP" >&2; exit 1; }

# 2. 打包未签名 IPA
rm -rf build/Payload && mkdir -p build/Payload
ditto "$APP" build/Payload/Reloc.app
( cd build && zip -qr Reloc-unsigned.ipa Payload )

echo "==> 完成: $(pwd)/build/Reloc-unsigned.ipa"
echo "下一步: 将该 IPA 拷到设备/Windows，用 SideSync 或 AltStore 自签安装；"
echo "        或直接用 packaging/adhoc-sign.sh 在 Mac 上做 ad-hoc 签名。"
