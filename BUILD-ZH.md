# NewFile 汉化版编译说明（Intel 黑苹果 Sequoia + Xcode 26.3）

汉化版改动：界面简体中文；设置里新增「新建后打开文件夹并选中文件」开关，默认关闭，新建后不再弹出访达窗口；已关掉自动检查更新，避免被原版英文版覆盖。

重要：这个 App 靠「App Group」在主程序和访达扩展之间共享设置，App Group 必须以你自己的 Team ID 开头。原作者的 Team ID（Q7VD7MTRL8）在你机器上用不了，必须换成你自己的，否则右键菜单可能不出现或设置不生效。用免费的个人 Apple ID 团队即可，不用付费开发者账号。

## 第 1 步：解压源码

把 zip 解压到桌面，文件夹名保持 newfile-zh。

## 第 2 步：安装 xcodegen（生成 Xcode 工程用）

仓库里没有现成的 .xcodeproj，需要 xcodegen 生成。终端执行：

```
brew install xcodegen
```

如果提示没有 brew，先装 Homebrew（需要能访问 GitHub）：

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

装完再执行上面那条 brew install xcodegen。

不想装 brew 的替代办法：到 https://github.com/yonaskolb/XcodeGen/releases 下载 xcodegen.zip，解压后把里面的 xcodegen 可执行文件放到源码文件夹里，第 3 步命令改成 ./xcodegen generate。

## 第 3 步：生成工程

终端进入源码文件夹：

```
cd ~/Desktop/newfile-zh
```

生成工程：

```
xcodegen generate
```

打开工程：

```
open NewFile.xcodeproj
```

## 第 4 步：在 Xcode 里选你的团队

1. 左侧点最上面的 NewFile 工程，中间选 NewFile target，点 Signing & Capabilities。
2. Team 下拉框选你的 Apple ID（没有就点 Add an Account 登录你的 Apple ID，选 Personal Team）。
3. 同样给 NewFileExtension target 选同一个 Team。
4. 记下 Team 名字后面括号里的 10 位 Team ID（例如 ABCDE12345）。

## 第 5 步：把 Team ID 换成你自己的

在 Xcode 左侧搜索 Q7VD7MTRL8，一共 3 处：Shared/SettingsStore.swift、App/NewFile.entitlements、Extension/NewFileExtension.entitlements，全部替换成你第 4 步记下的 Team ID。

也可以在终端一条命令全换（把 ABCDE12345 换成你的 Team ID）：

```
cd ~/Desktop/newfile-zh && sed -i '' 's/Q7VD7MTRL8/ABCDE12345/g' Shared/SettingsStore.swift App/NewFile.entitlements Extension/NewFileExtension.entitlements project.yml
```

注意：如果第 3 步工程已经生成，改完 project.yml 后要重新执行 xcodegen generate 再打开工程；只改那 3 个文件则不用。

## 第 6 步：编译

在 Xcode 左上角 scheme 选 NewFile，目标选 My Mac，按 ⌘B 编译。第一次会下载 Sparkle 依赖，需要联网，等它下完。

也可以终端编译（在源码文件夹里）：

```
xcodebuild -project NewFile.xcodeproj -scheme NewFile -configuration Release -destination 'platform=macOS' -derivedDataPath /tmp/newfile-dd build
```

## 第 7 步：安装

编译产物在 /tmp/newfile-dd/Build/Products/Release/NewFile.app（用 Xcode 编译的在 DerivedData 里，右键 Products 里的 NewFile.app → Show in Finder）。

先删掉旧版：把 /Applications 里原来的 NewFile 拖到废纸篓。

再把新编译的 NewFile.app 拖进 /Applications，打开一次。

## 第 8 步：启用扩展

系统设置 → 通用 → 登录项与扩展 → 已添加的扩展，打开 NewFile Extension。

如果列表里有两个 NewFile Extension（旧版残留），把旧的关掉、新的打开；分不清就两个都打开试右键，或重启一次电脑。

## 第 9 步：验证

桌面空白处右键 → 新建文本。文件直接出现在桌面，不再弹出文件夹窗口，就是成功了。

想恢复弹出：打开 NewFile → 设置（⌘,）→ 勾上「新建后打开文件夹并选中文件」。

## 常见问题

- 右键没有「新建文本」：多半是 Team ID 没换对，或扩展没启用。检查第 5 步 3 处是否都换了，再看第 8 步扩展开关。
- 打开 App 弹「NewFile 配置有误」：App Group 没通，同样是 Team ID 问题。
- 编译报签名错误：确认两个 target 都选了同一个 Team，且 Bundle Identifier 没被占用；被占用就把 dev.newfile 改成你自己的前缀（project.yml 和 entitlements 里 spks/spki 两行也要一起改）。
- 菜单还是英文：旧版设置残留。打开 NewFile 设置，把菜单名称手动改成「新建文本」即可；或删掉旧 App 后重启再装新版。
