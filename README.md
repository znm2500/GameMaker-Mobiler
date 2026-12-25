# GameMaker-Mobiler

一个用于将 GameMaker Studio（GMS1 / GMS2）Windows 游戏一键移植到 Android 平台的 WPF 桌面工具。

## ✨ 功能特性

- **一键移植**：拖拽或选择 `data.win`，自动完成版本检测 → data 修改 → APK 构建 → 对齐 → 签名全流程
- **版本识别**：通过 UndertaleModLib 读取游戏数据，识别引擎版本和编译方式
- **APK 模板库**：内置从 GMS2 `2.0.6` 到 `2024.14` 共 19 套官方运行时 APK 模板，按版本自动匹配（精确匹配 > 向上兼容 > 向下兼容 > 全局最新）
- **Mobile 集成脚本**：注入触控按键、F2 全屏、治疗按钮、中文优化、安卓系统键盘等移动端适配补丁
- **UTE 模板自动修复**：识别基于 Undertale Engine（UTE / GMU）模板的游戏，自动执行控制台与路径修复脚本
- **资源注入**：自动打包游戏全部资源（data / locale / bin / assets 目录）到 APK assets 区
- **自定义应用信息**：支持自定义应用名称、包名、版本号、应用图标（PNG）、启动画面（PNG）
- **深浅色主题**：内置浅色/深色两套 UI 主题，一键切换
- **实时日志与进度**：可视化移植进度 + 详细日志输出，支持随时取消

## 🛠️ 技术栈

- **框架**：.NET 10 + WPF (`net10.0-windows7.0`)
- **语言**：C#
- **核心依赖**：
  - [UndertaleModLib](https://github.com/krzys-h/UndertaleModTool) 与 Roslyn —— data.win 读写与脚本执行
  - [Apktool](https://apktool.org/) v3.0.3 —— APK 解包/重打包
  - [apksigner](https://developer.android.com/studio/command-line/apksigner) —— APK 签名
  - 便携 JRE（内置于 `Tools/jre`）—— 无需系统安装 Java
  - `Microsoft.Xaml.Behaviors.Wpf` —— WPF 交互行为

## 📦 构建与运行

### 安装与运行

使用 Windows 10 或更高版本的 x64 系统。安装 [Microsoft .NET 10 Desktop Runtime (x64)](https://dotnet.microsoft.com/download/dotnet/10.0) 后运行安装程序。安装包包含便携 Java、Android 工具、移植脚本和 19 套 APK 模板。

### 从源码打包

在 Windows 上安装 .NET 10 SDK 和 NSIS 3（已用 3.13 验证），然后在 PowerShell 中执行以下命令。

```powershell
git clone https://github.com/znm2500/GameMaker-Mobiler.git
cd GameMaker-Mobiler
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build-release.ps1
```

生成的安装包为 `artifacts/GameMaker-Mobiler-Setup.exe`，同目录的 `.sha256` 文件可用于校验。使用非默认安装路径时，可以在命令末尾追加 `-MakeNsis "D:\NSIS\makensis.exe"`。

首次从 Git 克隆后，`Tools/jre/bin` 目录缺失。脚本会下载对应的 Temurin 25.0.3+9 Windows x64 压缩包，核对 SHA-256 和已有 Java 模块后补齐该目录。离线构建时可提前准备同版本的 `bin` 和 NuGet 缓存。打包时会保留 Java 默认的类共享缓存，跳过其他 JVM 配置专用的缓存。

开发时可运行 `dotnet run --project GameMaker-Mobiler`。执行移植需要仓库中的 `Tools/` 和 `GMS2 APK/`，以及上一步恢复的 Java 运行文件。

### 验证发布流程

```powershell
dotnet run --project tests/ReleaseSmoke.csproj -c Release -- --apk
```

测试会生成临时 GMS1 和 GMS2 数据，检查关闭键盘时原始数据保持不变、启用键盘时图集和脚本成功写入。`--apk` 还会用中文路径构建测试 APK，校验数据、对齐和签名。省略此参数可仅测试数据处理。测试不需要提供游戏文件，也不会安装 APK。

## 🚀 使用指南

### 基础流程

1. **选择数据源**
   - 点击「浏览 data.win」按钮选择文件，或直接将 `data.win` / 游戏目录拖拽到虚线区域
   - 工具会自动：
     - 定位 `data.win` 并读取版本信息
     - 检测是否为 UTE 模板游戏（判断依据：`bin/` + `locale/` + `gmu_console.dll` 同时存在）
     - 显示引擎版本、字节码版本和编译方式

2. **填写应用信息**
   | 字段 | 说明 | 示例 |
   |------|------|------|
   | 应用名称 | APK 展示名称 | `MyGame` |
   | 包名 | Android 包名，需符合 Java 包命名规范 | `com.example.mygame` |
   | 版本号 | `versionName`，任意字符串 | `1.0.0` |
   | 应用图标 | 可选，PNG 格式，留空用模板默认 | `icon.png` |
   | 加载图片 | 可选，PNG 格式，留空用模板默认 | `splash.png` |

3. **配置 Mobile 选项**
   - 勾选「植入游戏键盘」解锁以下子选项：
     - **F2 全屏模式** (`mobile_f2`)：注入 F2 切换全屏的按键映射
     - **治疗按钮** (`mobile_heal`)：移动端屏幕上添加治疗按钮
     - **中文优化** (`mobile_cn`)：启用中文环境下的渲染与输入优化
     - **安卓系统键盘** (`Android_System_Keyboard`)：使用系统 IME。GMS1 缺少对应接口，会跳过此选项并记录日志
     - **双摇杆模式** (`dual_controls`)：启用双摇杆控制
   - 「把音乐内置进 data.win」会读取游戏目录中的 `.ogg` 和 `.wav` 文件

4. **开始移植**
   - 点击「开始移植」，选择 APK 输出路径
   - 进度条与日志窗口实时显示状态，可随时点击「取消」中止
   - 移植成功后弹窗提示 APK 保存位置

### 版本检测说明

程序通过 UndertaleModLib 完整读取 `data.win`，根据数据块特征解析 `GeneralInfo` 中的引擎版本、字节码版本，并调用 `IsYYC()` 检查编译方式。

### APK 模板匹配规则

`GMS2 APK/` 目录内共 19 套模板（`2.0.6` ~ `2024.14`），按以下优先级匹配：

1. **精确匹配**：Major + Minor 完全一致，取最高 Revision
2. **向上兼容**：同 Major 取 ≥ 游戏版本的最低模板（推荐）
3. **向下兼容**：同 Major 所有模板 < 游戏版本，取最高模板
4. **全局最新**：无同 Major 模板时，使用全局最新模板

## 📁 项目结构

```
GameMaker-Mobiler/
├── GameMaker-Mobiler/                # WPF 主项目
│   ├── Services/
│   │   ├── DataWinVersionReader.cs   # data.win 版本解析（核心）
│   │   ├── UtmtService.cs            # 内置 UTMT 脚本引擎：Mobile 集成 + UTE 修复
│   │   ├── UtmtScriptGlobals.cs      # CSX 脚本全局对象与执行宿主
│   │   ├── ApkBuilder.cs             # APK 构建管线（解包→注入→重打包→对齐→签名）
│   │   └── GameInfo.cs               # 游戏上下文记录
│   ├── Styles/
│   │   ├── DarkTheme.xaml            # 深色主题资源字典
│   │   └── LightTheme.xaml           # 浅色主题资源字典
│   ├── MainWindow.xaml(.cs)          # 主窗口 UI + 交互逻辑
│   ├── App.xaml(.cs)                 # 应用入口 + 主题切换
│   ├── LogEntry.cs                   # 日志条目模型
│   └── GameMaker-Mobiler.csproj
├── GMS2 APK/                         # 各版本 GameMaker Android 运行时模板
│   ├── 2.0.6.apk  2.2.2.apk  2.3.0.apk ... 2024.14.apk
│   └── （共 19 个模板）
├── Tools/
│   ├── 移植脚本/
│   │   ├── 安卓脚本v2.0/
│   │   │   ├── Mobile集成脚本.csx     # 注入 Mobile 控件对象与全局变量
│   │   │   └── MobileScript/          # GML 源：触控按键/全屏/控制对象
│   │   ├── 导入所有音乐.csx
│   │   └── Ute 修复脚本/
│   │       ├── Ute控制台和路径修复.csx        # GMS ≥2.3.0 的 UTE 修复
│   │       └── 低于GMS 2.3.0的脚本/          # GMS <2.3.0 的旧版修复
│   ├── apktool_3.0.3.jar             # APK 解包/重打包工具
│   ├── apksigner.jar                 # APK 签名工具
│   ├── zipalign.exe                  # APK 对齐工具
│   ├── w.jks                         # 随附的测试签名文件
│   └── jre/                          # 便携 JRE（Java 运行时）
├── build-release.ps1                 # 还原工具、发布应用、生成安装与卸载清单
├── Setup.nsi                         # NSIS 安装程序
├── GameMaker-Mobiler.sln             # Visual Studio 解决方案
└── NuGet.config
```

## 🧩 核心模块

### DataWinVersionReader
`DataWinVersionReader.Read(path)` → `DataWinVersion` record

| 字段 | 说明 |
|------|------|
| Major / Minor / Release / Build | 四层版本号 |
| BytecodeVersion | GMS 字节码版本（14~17 常见） |
| IsGameMaker2 | `Major >= 2` |
| DisplayVersion | 格式化展示字符串，如 `GMS2 2024.14 (bytecode 17)` |
| IsYyc | 是否使用 YYC 编译 |
| RawGen8Version | 读取后的四段版本号 |
| ChunkNameFloor | 文件包含的数据块名称 |
| StructuralFloor | 读取与编译方式检测说明 |

### ApkBuilder 管线

```
FindTemplateApk()                   按版本匹配 APK 模板
BuildApkAsync()
  ├─  5%  创建临时工作目录
  ├─ 20%  BuildWithApktoolAsync()
  │       ├─ Apktool d  解包模板 APK
  │       ├─ PatchDecodedManifest()  替换包名/版本/名称
  │       ├─ PatchDecodedPackageNames()  重命名 smali 目录并替换包名
  │       ├─ 复制 game.droid 到 assets/
  │       ├─ CopyGameResources()     复制 locale/bin/data/assets
  │       │   └─ (UTE) StripLocalePrefixes() / RemoveGmuConsoleDll()
  │       └─ Apktool b  重新构建未签名 APK
  ├─ 50%  ReplaceApkIcon()           替换 mipmap 图标
  ├─ 55%  ReplaceApkSplashScreen()   替换启动画面
  ├─ 60%  ZipAlignApkAsync()         ZIP 对齐
  ├─ 70%  SignApkAsync()             使用 apksigner 签名
  └─ 90%  复制到最终输出路径
```

构建依赖随附的 Java、Apktool、zipalign、apksigner 和测试签名文件。缺少这些文件时，程序会报错并停止生成 APK。

### UtmtService 脚本执行

`ModifyDataWin(dataWinPath, options, outputFileName, ct)` 接收 7 个布尔选项，按顺序执行以下步骤。

1. **Mobile 集成脚本**（`add_mobilekey=true` 时）：`Mobile集成脚本.csx` 注入触控对象
2. **UTE 修复脚本**（检测到 UTE 时自动执行）：
   - GMS ≥ 2.3.0 → `Ute控制台和路径修复.csx`（`Lang_LoadString` 等脚本改为相对路径，移除控制台宏）
   - GMS < 2.3.0 → `旧版Ute控制台和路径修复.csx`
3. **按需导入音乐**，执行 `Tools/移植脚本/导入所有音乐.csx`
4. **写入全局变量**，存在触控对象时通过 `CodeImportGroup` 更新 `gml_Object_mb_cont_mobile_Create_0` 中的 6 个控制开关。无需修改时保留原始数据

## 📱 支持的 GameMaker 版本

| 版本系列 | 状态 | 对应模板 |
|----------|------|----------|
| GMS 1.x | ✅ 基础支持（字节码 14~16） | 用 GMS2 模板兼容运行 |
| GMS 2.0.x | ✅ | `2.0.6.apk` |
| GMS 2.2.x | ✅ | `2.2.2.apk` |
| GMS 2.3.x | ✅ | `2.3.0.apk` / `2.3.2.apk` / `2.3.7.apk` |
| GMS 2022.x | ✅ | `2022.1` ~ `2022.12` 共 6 套 |
| GMS 2023.x | ✅ | `2023.2` / `2023.4` / `2023.6` / `2023.11` |
| GMS 2024.x | ✅（含 SOND 2024.6 / AGRP 2024.14 结构检测） | `2024.8` / `2024.11` / `2024.13` / `2024.14` |

## ⚠️ 常见问题

**Q: 提示「未找到任何 APK 模板文件」**
A: 安装版请检查程序旁的 `GMS2 APK/` 目录。开发版请检查仓库根目录下的同名目录是否包含 19 个 `.apk` 文件。

**Q: 移植后 APK 闪退**
A: 常见原因：
1. 版本模板严重不匹配（GMS1 用过高模板）—— 查看日志确认「使用模板」行
2. 包名含非法字符 —— 必须匹配 `^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$`
3. 自定义图标/启动画面尺寸异常 —— 建议先用默认资源验证

**Q: UTE 游戏启动后报路径错误**
A: 确认日志中出现「执行 UTE 修复脚本」，且应用状态栏显示「✓ UTE 模板游戏」。若仍有问题，手动检查 `locale/*/string.txt` 是否去掉了 `./` 前缀。

## 📄 License

本项目集成了多个第三方工具，使用时请遵循其各自许可证：
- UndertaleModLib：[UndertaleModTool 项目](https://github.com/krzys-h/UndertaleModTool)
- Apktool：Apache 2.0
- JRE：[GPLv2 with Classpath Exception](Tools/jre/NOTICE)
- GameMaker 运行时 APK 模板版权归 YoYo Games / Opera 所有
