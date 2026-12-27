# Z-FontBuilder 平台兼容性（PLATFORM_COMPATIBILITY）

## 1. 结论

- 平台：Windows 11；架构：x64；状态：已验证；说明：开发与全部端到端验证环境；单屏 1920 × 1080，100% 缩放
- 平台：Windows 10；架构：x64；状态：目标支持；说明：只用 Windows 基础 GDI API（`CreateFontIndirectW`、`TextOutW`、`GetTextMetricsW`、`EnumFontFamiliesExW`、`CreateDIBSection`）
- 平台：Windows 7 / 8；架构：x64；状态：不承诺；说明：未测试
- 平台：Windows ARM64；架构：arm64；状态：未测试；说明：需 FPC 交叉编译与 LCL arm64 支持
- 平台：macOS / Linux；架构：—；状态：不支持；说明：字形栅格化依赖 Windows GDI（`Z.FontBuilder.GDI` 整个单元在 `{$IFDEF MSWINDOWS}` 内），非 Windows 构建调用会抛异常
- 编译器范围：Free Pascal 3.2.2 + Lazarus LCL（FPC/LCL）；状态：已验证；说明：项目只提供 FPC/Lazarus 工程（`.lpr/.lpi` + `.lfm`），不提供 Delphi 工程，不依赖 Delphi、FMX、VCL，不以 Delphi 为支持目标（Z 系正在剥离 Delphi）；源码里的 `{$DEFINE FPC_DELPHI_MODE}` 只是 FPC 的 Delphi 语法兼容模式开关，用的是 FPC 编译器

## 2. 已验证环境

- 编译器：Lazarus（FPC 3.2.2，x86_64-win64），PascalMake 生成 `.lpi` 后 `lazbuild` 构建三个工程。
- 系统：Windows 11 x64。
- 显示：单显示器 1920 × 1080 @ 100% 缩放。
- 系统字体：247 个家族（LCL `Screen.Fonts`），GDI 枚举 204 个可见家族（去 `@` 竖排）。

## 3. 能力与验证状态

- 能力：CLI 构建 `.zFont`（8 位置参数 + 命名参数）；Windows 11 x64：已验证（Tahoma 16 pt AA GBK 全量、Tahoma 18 pt AA BOLD ASCII 全量、24 / 28 pt 95 字符探针）；Windows 10 x64：预期可用；依据：纯 GDI + `TFontRaster`。
- 能力：CLI `--list-fonts` / `--inspect` / `--selfcheck`；Windows 11 x64：已验证。
- 能力：MCP stdio 服务 4 个工具；Windows 11 x64：已验证（完整会话 E2E）；Windows 10 x64：预期可用；依据：标准输入输出 + 纯 FPC JSON 解析单元。
- 能力：LCL 工作台（字体列表 / 过滤 / 选项 / 预览 / 生成 / 自检 / `--demo` / `--auto`）；Windows 11 x64：已验证；Windows 10 x64：预期可用；依据：LCL（Win32 控件集）。
- 能力：斜体（Italic）选项；Windows 11 x64：代码路径已编译，未单独实拍对照。
- 能力：高 DPI 缩放；状态：未实测。

## 4. 已知限制与未验证项

- **仅 Windows**：GDI 栅格化是硬依赖；其它平台需另写栅格后端（`Z.FontBuilder.Core.BuildFontRasterFromChars` 已经是唯一调用 `TGDIGlyphRenderer` 的地方）。
- **GUI 字体枚举**：`Z.FontBuilder.GDI.EnumerateSystemFonts`（`EnumFontFamiliesExW`）在 LCL 进程里会卡死，工作台因此改用 LCL `Screen.Fonts`；CLI / MCP 仍走 GDI 枚举。两处清单数量不同属预期。
- **构建耗时**：6.5 万字符全字集单线程约 2.5 分钟（Tahoma 16 pt AA 148 秒，12.7 MB，图集 6538 × 9288），字号越大产物越大；95 字符探针亚秒级。
- **字体匹配**：按家族名交给 GDI 解析，字体不存在时 GDI 回退到系统默认字体，结果不报错；请先用 `--list-fonts` 确认家族名。
- **字形去重**：`TFontRaster.Build` 会对相同位图（空白、`.notdef` 等）做 MD5 去重，所以 `inspect` 的 `glyphs` 小于构建时的 `glyphs`。
- **截图**：`demos/screenshots/` 为 `PrintWindow` 抓取的窗口画面；未抓取高 DPI 与多显示器（工作台本身不涉及多显示器）。
- **打包**：未提供安装包，Release 以便携 zip 形式附带三个 exe 与文档。

## 5. 性能基线（实测）

- `--selfcheck`（Tahoma 24 pt AA，95 字形）：约 0.5 秒内完成（含构建与读回），产物 20,872 字节，图集 300 × 568。
- `--demo` 工作台启动到构建完成并截图：约 4 秒内（含窗口初始化）。
- Tahoma 16 pt AA 全字集：148 秒，65,375 个请求字符 → 53,434 个开启字形，12,743,025 字节。
- Tahoma 18 pt AA BOLD 全字集：产物 16,256,985 字节，图集 7293 × 10216。