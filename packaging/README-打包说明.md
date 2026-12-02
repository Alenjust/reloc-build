# Reloc 1.0.7 打包说明（Windows → Mac 编译 → 安装到设备）

本目录是给你的 **Mac 端打包工具包**，配合外层解压出来的 Reloc 源码一起使用。
iOS 应用只能在 macOS 上编译，所以流程固定为：

```
Windows 准备源码 + 本工具包 → 拷到 Mac(自己的/朋友的/云Mac/GitHub Actions)
  → 编译出未签名 IPA → 拷回 Windows/设备 → 用 SideSync 或 AltStore 自签安装到你的 iPhone
```

## 文件清单
| 文件 | 作用 |
|---|---|
| `build-unsigned-ipa.sh` | 编译源码并产出 `build/Reloc-unsigned.ipa`（无需任何开发者账号） |
| `adhoc-sign.sh` | （可选，需已付费开发者账号）用 Ad-Hoc 证书 + 描述文件直接签出可装 IPA |
| `reloc-iosbuild.yml` | （可选，无 Mac 时）GitHub Actions macOS 云编译工作流 |

---

## 路线 A：有 Mac（本机 / 朋友 / 云 Mac，如 MacinCloud、AWS EC2 Mac）

1. 把**整个源码目录**（含本 `packaging/` 目录）拷到 Mac 上，例如 `~/Reloc/`。
2. 终端执行：
   ```bash
   cd ~/Reloc
   chmod +x packaging/*.sh
   ./packaging/build-unsigned-ipa.sh
   ```
   需要 Xcode 15+（命令行工具即可，`xcodebuild -version` 能输出版本就 OK）。
3. 编译成功后得到：
   ```
   build/Reloc-unsigned.ipa
   ```
4. 安装到你的 iPhone（两种方式二选一）：
   - **Windows + SideSync**（推荐，免 Mac 二次参与）：
     1. 电脑上安装 [SideSync](https://sidesync.org/) for Windows，用你的 Apple ID 登录；
     2. iPhone 通过 Wi-Fi 与电脑在同一网络，保持「设置 → 通用 → 关于本机」中该 Apple ID 已激活过；
     3. 打开 SideSync → 导入 `Reloc-unsigned.ipa` → 安装到设备。
     装完即可以正常使用；**Ad-Hoc 签名有效期约 7 天，到期用 SideSync 一键续签**。
   - **设备端 AltStore**：AirDrop / 网盘把 IPA 传到 iPhone → 安装 App Store 版 AltStore → 打开并登录同一 Apple ID → 导入该 IPA 安装。

## 路线 B：没有 Mac，用 GitHub Actions 云编译

1. 把源码（含 `packaging/`）推到你的 GitHub 仓库（建议私有）：
   ```bash
   git init && git add . && git commit -m "reloc 1.0.7 source"
   git remote add origin https://github.com/<你>/<reloc>
   git push -u origin main
   ```
2. 把 `packaging/reloc-iosbuild.yml` 复制到仓库的 `.github/workflows/reloc-iosbuild.yml`，提交并 push。
3. GitHub 会自动在 macOS runner 上编译；跑完后在 **Actions → 该次运行 → Artifacts** 里下载 `Reloc-unsigned`（即未签名 IPA）。
4. 后续同路线 A 第 4 步（SideSync / AltStore 安装）。

## 路线 C（可选）：已付费开发者账号，直接出 Ad-Hoc IPA

需要 developer.apple.com 上有 Ad-Hoc 描述文件：
- 勾选后台能力 **Location updates**、**Audio**；
- 加入你 iPhone 的 **UDID**（Xcode → 设备里看，或设备「序列号」页可查）。

然后：
```bash
P12_PASSWORD="导出p12时的密码" \
./packaging/adhoc-sign.sh build/Reloc-unsigned.ipa 证书.p12 描述文件.mobileprovision
# 产出 build/Reloc-adhoc.ipa，可直接用 AltStore/SideSync 装到已加 UDID 的设备
```

---

## 常见问题
- **编译报 `xcodegen: command not found`**：本工程已自带 `Reloc.xcodeproj`，不需要 XcodeGen；如你删过工程文件，`brew install xcodegen && xcodegen generate` 重新生成。
- **SideSync 导入提示损坏**：按项目 README 建议，用电脑浏览器/网盘完整下载 IPA 再导入（Safari 直接下 IPA 易截断）。
- **7 天后应用打不开**：Ad-Hoc 证书过期，SideSync/AltStore 里点「重新签名 / 更新」即可。
- **功能提醒**：Reloc 是虚拟定位（模拟 GPS）工具，必须装在 **iOS 16+ 真机** 上使用；模拟器没有真实定位权限链路，仅作 UI 预览。
