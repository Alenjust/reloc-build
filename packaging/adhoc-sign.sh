#!/usr/bin/env bash
# 在 macOS 上对「未签名 IPA」做 Ad-Hoc 签名（需要已付费 Apple 开发者账号）
# 前置: 在 developer.apple.com 创建 Ad Hoc 描述文件，勾选
#       "Location updates" 和 "Audio" 后台模式，并加入设备 UDID
# 用法:  ./packaging/adhoc-sign.sh <Reloc-unsigned.ipa> <证书.p12> <描述文件.mobileprovision> [签名名称]
#   p12 可用:  开发者门户下载 .cer + .p12，或 Xcode 导出
#   签名名称可省略，默认使用 keychain 中第一个 "iPhone Distribution"/"Apple Distribution" 身份
set -euo pipefail
cd "$(dirname "$0")/.."

IPA="${1:-}"; P12="${2:-}"; PROF="${3:-}"; IDENTITY="${4:-}"
if [ -z "$IPA" ] || [ -z "$P12" ] || [ -z "$PROF" ]; then
  echo "用法: $0 <未签名.ipa> <证书.p12> <描述文件.mobileprovision> [签名名称]" >&2
  exit 1
fi

WORK=build/adhoc-work
rm -rf "$WORK" && mkdir -p "$WORK/app"

# 1. 解包
unzip -q "$IPA" -d "$WORK/app"
APP="$WORK/app/Payload/Reloc.app"
[ -d "$APP" ] || { echo "错误: IPA 内没有 Payload/Reloc.app" >&2; exit 1; }

# 2. 导入 p12 到临时 keychain
#    若 p12 有导出密码: P12_PASSWORD="你的密码" ./adhoc-sign.sh ...
KC="$WORK/kc.db"
security create-keychain -f "$KC"
security unlock-keychain "" "$KC" 2>/dev/null || true
security import "$P12" -A -k "$KC" -P "${P12_PASSWORD:-}" -f identity
security set-keychain-settings -u "$KC"

# 3. 选择签名身份
if [ -z "$IDENTITY" ]; then
  IDENTITY=$(security find-identity -v -p codesigning "$KC" | head -n 1 | sed -E 's/^ *[0-9]+] *"(.*)".*/\1/')
  [ -n "$IDENTITY" ] || { echo "错误: keychain 中没有可用签名身份" >&2; exit 1; }
fi

# 4. 签名二进制与框架(如有)
find "$APP" -type d -name "*.framework" -exec codesign -f -o runtime --sign "$IDENTITY" -k "$KC" --timestamp=none {} \; 2>/dev/null || true
find "$APP" -type d -name "*.dSYM" -prune -o -type f -name "*.dylib" -print | while read -r f; do
  codesign -f -o runtime --sign "$IDENTITY" -k "$KC" --timestamp=none "$f"
done
codesign -f -o runtime --sign "$IDENTITY" -k "$KC" --timestamp=none "$APP"

# 5. 嵌入描述文件
mkdir -p "$APP"
cp "$PROF" "$APP/embedded.mobileprovision"

# 6. 重新打包
cd "$WORK/app"
rm -f "../Reloc-adhoc.ipa"
zip -qr "../Reloc-adhoc.ipa" Payload
cd - >/dev/null
rm -f "$KC"
cp "$WORK/Reloc-adhoc.ipa" build/Reloc-adhoc.ipa

echo "==> 完成: $(pwd)/build/Reloc-adhoc.ipa"
echo "该 IPA 可直接通过 AirDrop/Files 传到已配对设备, 用 AltStore/SideSync 侧载安装。"
