# Z-FontBuilder 平台兼容性（PLATFORM_COMPATIBILITY）

## 1. 结论

- 平台：Windows 11；架构：x64；状态：已验证；说明：开发与全部端到端验证环境；单屏 1920 × 1080，100% 缩放
- 平台：Windows 10；架构：x64；状态：目标支持；说明：只用 Windows 基础 GDI API（`CreateFontIndirectW`、`TextOutW`、`GetTextMetricsW`、`EnumFontFamiliesExW`、`CreateDIBSection`）
- 平台：Windows 7 / 8；架构：x64；状态：不承诺；说明：未测试
- 平台：Windows ARM64；架构：arm64；状态：未测试；说明：需 FPC 交叉编译
- 平台：macOS / Linux；架构：—；状态：不支持；说明：字形栅格化依赖 Windows GDI（`Z.FontBuilder.GDI` 整个单元在 `{$IFDEF MSWINDOWS}` 内），非 Windows 构建调用会抛异常
- 编译器范围：Free Pascal 3.2.2（FPC）；状态：已验证；说明：只提供 FPC 工程（`.lpr/.lpi`），不含任何 Delphi 工程或界面代码；源码里的 `{$DEFINE FPC_DELPHI_MODE}` 只是 FPC 的 Delphi 语法兼容模式开关，使用的是 FPC 编译器

## 2. 已验证环境

- 编译器：Lazarus（FPC 3.2.2，x86_64-win64），PascalMake 生成 `.lpi` 后 `lazbuild` 构建两个工程（CLI + MCP）。
- 系统：Windows 11 x64。
- 显示：单显示器 1920 × 1080 @ 100% 缩放。

## 3. 能力与验证状态

- 能力：CLI 构建 `.zFont`（8 位置参数 + 命名参数，含 `--core` / `--beautify`）；Windows 11 x64：已验证（Tahoma 24/28 pt 95 字符探针、Tahoma 28 pt 锐利/旧 AA/无 AA 三路对照、微软雅黑 UI 28 pt CORE = 22,614 请求 → 21,864 字形）；Windows 10 x64：预期可用；依据：纯 GDI + `TFontRaster`。
- 能力：CLI `--list-fonts` / `--inspect` / `--selfcheck`；Windows 11 x64：已验证。
- 能力：MCP stdio 服务 4 个工具（build_font 支持 `beautify` / `core`）；Windows 11 x64：已验证（完整会话 E2E）；Windows 10 x64：预期可用；依据：标准输入输出 + 纯 FPC JSON 解析单元。
- 能力：斜体（Italic）选项；Windows 11 x64：代码路径已编译，未单独实拍对照。
- 能力：主进程 + 每字体独立子进程并行构建；状态：未在本仓库实现（当前为单进程逐字体构建，规避 GDI DC 多线程限制）。

## 4. 已知限制与未验证项

- **仅 Windows**：GDI 栅格化是硬依赖；其它平台需另写栅格后端（`Z.FontBuilder.Core.BuildFontRasterFromChars` 已经是唯一调用 `TGDIGlyphRenderer` 的地方）。
- **构建耗时**：95 字符探针亚秒级；CORE 2.26 万请求在微软雅黑 UI 28 pt 下 73.9 秒（6.46 MB）；旧 GBK 全量 5.1 万请求约 308.5 秒（28.18 MB）；字号越大产物越大。
- **字符集边界**：CORE 只保留中文 U+4E00..U+9FFF、中文符号/全角、95 可打印 ASCII、英文标点、BMP Emoji/符号区；假名/谚文/希腊/西里尔等省略。`.zFont` 字符表是 16 位 UTF-16 索引（0..0xFFFF），补充平面 Emoji（U+1F000+）无法写入当前格式。
- **旧 GBK / FULL 开关**：保留兼容，仅在 CORE 关闭时生效；依赖 `Z.FastGBK` 字典资源，FPC 构建下未链接 `fastgbk_res.obj` 时 GBK 词表可能不完整，因此不再作为推荐路径。
- **字体匹配**：按家族名交给 GDI 解析，字体不存在时 GDI 回退到系统默认字体，结果不报错；请先用 `--list-fonts` 确认家族名。
- **字形去重**：`TFontRaster.Build` 会对相同位图（空白、`.notdef` 等）做 MD5 去重，所以 `inspect` 的 `glyphs` 小于构建时的 `glyphs`。
- **打包**：Release 以便携 zip 形式附带两个 exe 与文档；桌面工作台见独立项目 Z-FontStudio。

## 5. 性能基线（实测）

- `--selfcheck`（Tahoma 24 pt AA + 锐利美化，95 字形）：约 0.5 秒内完成（含构建与读回），产物 10,737 字节，图集 300 × 568。
- Tahoma 28 pt ASCII 95 字符：AA + 美化 12,422 字节（图集 330×648）；旧 AA 24,476 字节；无 AA 5,633 字节（图集 329×648）。
- 微软雅黑 UI 28 pt CORE（AA + 锐利美化）：73.9 秒，22,614 个请求字符 → 21,864 个去重字形，6,455,161 字节，图集 6805 × 9480。
- 微软雅黑 UI 28 pt 旧 GBK 全量（对照）：308.5 秒，51,334 个去重字形，28,182,386 字节。