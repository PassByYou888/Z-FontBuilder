# 更新日志（CHANGELOG）

本项目遵循语义化版本；版本号与 `src/Z.FontBuilder.Types.pas` 的 `FBAppVersion` 保持一致。

## 仓库维护（2026-12-27）

- 明确 `src/Z.FontBuilder.*.pas` 为平台相关库的唯一源码归口（依赖 Windows GDI，不再寄放平台无关共享库）；`source-data/codebuilder/Z-FontBuilder.code_cfg` 移除历史 `src` 导出规则，仅保留依赖闭包导出配方，并新增 `source-data/codebuilder/README.md`。无功能改动，版本保持 v1.1.0。

## v1.1.0（2026-12-27）字形锐利美化 + CORE 精简字符集

### 新增

- **锐利美化（Beautify，默认开启）**：AA 开启时不再走旧版「4 邻域平滑 `Antialias32` + 双线性 `Scale(1/4)`」的双重模糊链路，改为直接读取 4 倍超采样 GDI DIB，做精确 4×4 盒式降采样（真实面积覆盖率），再过 smoothstep S 曲线 LUT（`FBSharpLo=0.22`、`FBSharpHi=0.78`）。边缘过渡约 1 像素且字干实心，消除灰边/朦胧，放进 Z 光栅引擎线性采样后仍清晰；`FontInfo` 追加 ` (Sharp)`（如 `Microsoft YaHei UI (AA) (Sharp)`）。`--beautify=0` 可回退旧 AA 管线做 A/B 对照。
- **CORE 精选字符集（默认开启）**：`IsCoreChar` 纯 Unicode 判定，只收录中文 U+4E00..U+9FFF、中文标点/全角符号、95 个可打印 ASCII、英文标点、BMP Emoji/符号区（箭头、杂项技术、几何图形、杂项符号、装饰符号、符号箭头及 © ® ™ ☺ ✓ ✈ 等）；省略假名、谚文、希腊、西里尔等其他文字。微软雅黑 UI 28 pt 实测：22,614 请求 → 21,864 字形，6,455,161 字节，73.9 秒（旧 GBK 全量 51,334 字形 / 28,182,386 字节 / 308.5 秒，体积约 -77%）。
- **`.zFont` 命名新增 `(CORE)` 后缀**（同时开 CORE 与 ASCII 时只写 `(CORE)`）；`FontInfo` 记录 ` (AA)` + ` (Sharp)`。
- **CLI**：新增 `--core=`、`--beautify=`（别名 `--sharp=`）；命名参数未指定字符集时默认 `--core=1`；显式给旧开关但未给 `--core` 时自动关闭 CORE 走旧语义；8 位置参数保持旧语义（Core=false、Beautify=true）。
- **MCP**：`fontbuilder_build_font` 新增 `beautify`（默认 true）、`core`（默认 true）；返回 JSON 新增 `beautify`、`charset_core` 字段。
- **LCL 工作台**：新增「美化（锐利）」（默认勾选）与「中文+符号+Emoji（CORE 推荐）」（默认勾选）复选框；标题/副标题/预览状态更新；修正选项区控件文字重叠；`--demo` / 快速示例仍为 Tahoma 28 pt AA 95 字符样本。
- **预览文本 / 截图**：默认预览改为中文 + 英文 + 全角 + 中文标点 + BMP Emoji；新增 `demos/screenshots/sharp_compare.png`（锐利 / 旧 AA / 无 AA 三路对照）与 `demos/screenshots/core_showcase.png`（CORE 字符集光栅展示）。
- 文档全面更新：`README.md` / `README_en.md` / `docs/DESIGN.md` / `docs/LEGACY_FMX.md` / `docs/MCP_API.md` / `docs/verification.md` / `PLATFORM_COMPATIBILITY.md` / `llms.txt` / `source-data/manifest.json`。

### 修复 / 调整

- `ASCII` 开关改为真正的 95 个可打印 ASCII（0x20..0x7E）；1.0.0 中它经 `Z.FastGBK.IfGBKChar` 会带出全角/CJK 等大字符集，导致体积异常。
- 旧 `GBK / FULL` 开关仅在 CORE 关闭时走 `IfGBKChar`，避免与 CORE 叠加时意外膨胀。
- 支持 `MakeFontBuildOptionEx(fontName, size, aa, beautify, bold, italic, ascii, core, gbk, full)` 与 `TFontBuildOption.Beautify` / `CharsetCore`；旧 `MakeFontBuildOption` 签名保持兼容（Core=false，Beautify=true）。
- 工作台选项区布局修正，第一行 5 个复选框与第二行 4 个复选框不再重叠。

### 实测

- CLI `--selfcheck`：`Tahoma (AA) (Sharp)`，95 字形，10,737 字节，图集 300×568。
- Tahoma 28 pt ASCII 三路：AA+Beautify 12,422 B（330×648）/ 旧 AA 24,476 B（330×648）/ 无 AA 5,633 B（329×648）。
- CORE 成员校验：ASCII 18/18、中文 14/14、中文符号 19/19、全角 9/9、BMP Emoji 18/18 全部命中；假名/谚文/希腊/西里尔 0 命中。
- MCP `fontbuilder_selfcheck` 与 `fontbuilder_build_font`（含 `beautify=false, core=false, ascii=true` 旧语义）E2E 通过；LCL `--auto` 退出码 0，`--demo` / 自检截图已更新。

### 已知限制

- `.zFont` 字符表为 16 位索引（0..0xFFFF）：CORE 只能收录 BMP Emoji/符号区，补充平面 Emoji（U+1F000+，如 😀 🚀）无法写入当前格式。
- 旧 `GBK / FULL` 依赖 `Z.FastGBK` 字典资源；FPC 构建未链接 `fastgbk_res.obj` 时 GBK 词表可能不完整，已不再作为推荐路径。
- 工作台主进程 + 每字体独立子进程的并行构建机制尚未实现（当前单进程逐字体构建）。

## v1.0.0（2026-12-27）首个公开发布

### 新增

- 纯 Free Pascal 字体构建核心（6 个单元 `src/Z.FontBuilder.*.pas`，FPC 3.2.2 + Lazarus LCL，不提供 Delphi 工程、不依赖 Delphi/FMX/VCL）：
  - `Z.FontBuilder.Types`：选项记录（字号 4..512、AA、BOLD、Italic、ASCII / GBK / FULL）、校验、`.zFont` 文件命名规则 `字体_[(BOLD)]字号[(Italic)][(ASCII)][(GBK)][(FULL)].zFont`。
  - `Z.FontBuilder.Charset`：按 `Z.FastGBK.IfGBKChar` 枚举 BMP 字符集，另有 95 个可打印 ASCII 探针字集。
  - `Z.FontBuilder.GDI`：Windows GDI 内存 DIB 字形栅格化（单元高 = 2 × 字号 pt，AA 时 4 倍超采样 + `Antialias32` + `Scale(1/4)`），系统字体家族枚举。
  - `Z.FontBuilder.Core`：`BuildFontRaster` / `BuildFontFile` / `BuildFontFileFromChars` / `InspectZFontFile` / `ListSystemFonts`。
  - `Z.FontBuilder.JSON`：极简 JSON 解析。
  - `Z.FontBuilder.MCP`：stdio JSON-RPC 2.0 服务，4 个工具。
- `zfontbuilder-cli.exe`：兼容原 FMX 控制台工具的 8 位置参数；命名参数 `--font= --size= --out= --aa= --bold= --italic= --ascii= --gbk= --full= --overwrite`；`--list-fonts[=filter]`、`--inspect=`、`--sample`、`--selfcheck`、`--version`、`--help`；构建后自动读回校验。
- `zfontbuilder-mcp.exe`：MCP 协议 `2025-06-18`，工具 `fontbuilder_list_fonts`、`fontbuilder_build_font`、`fontbuilder_inspect_zfont`、`fontbuilder_selfcheck`。
- `ZFontBuilderLab.exe`：Lazarus LCL 工作台（`.lfm` + `.pas` 成对），字体过滤 + 勾选列表、字号 / AA / BOLD / Italic / 快速示例 / ASCII / GBK / FULL / 输出目录、所选字体实时预览、构建日志、「生成所选字体」「自检」按钮；支持 `--demo`、`--auto`、`--version`。
- `dep/`：随仓库一起开源的 Z 系运行时闭包（303 个文件，含 `Z.MemoryRaster`、`Z.DrawEngine`、`Z.FastGBK`、`Z.Agg.*` 等），不依赖外部包即可构建。
- `pmmake.pms`：三个工程的 PascalMake 定义，生成 `.lpi` 并构建到 `demos/lazarus/Binary/`。
- 工程留档 `source-data/`：CodeBuilder 配置、Pascal unit rewriter 作业（路径已脱敏）、产物与截图清单 `manifest.json`。
- 文档：`README.md`、`README_en.md`、`docs/DESIGN.md`、`docs/LEGACY_FMX.md`、`docs/MCP_API.md`、`docs/verification.md`、`PLATFORM_COMPATIBILITY.md`、`LICENSE_OVERVIEW.md`、`THIRD_PARTY_NOTICES.md`、`LICENSES/`、`llms.txt`。
- 截图：`demos/screenshots/lab_demo.png`（`--demo` 构建 Tahoma 28 pt 95 字符示例）、`demos/screenshots/lab_selfcheck.png`（点击「自检」后）。

### 已知限制

- 仅支持 Windows（字形栅格化依赖 GDI）。
- 工作台字体列表取自 LCL `Screen.Fonts`，CLI / MCP 取自 GDI 枚举，两处计数不同。
- 6.5 万字符全字集构建约 2.5 分钟（单线程，Tahoma 16 pt AA 实测 148 秒）。
- 未提供安装包；未做高 DPI 与多字体批量构建的自动化验证。