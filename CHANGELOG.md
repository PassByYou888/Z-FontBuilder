# 更新日志（CHANGELOG）

本项目遵循语义化版本；版本号与 `src/Z.FontBuilder.Types.pas` 的 `FBAppVersion` 保持一致。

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