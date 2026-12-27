# Z-FontBuilder 系统设计（DESIGN）

## 1. 目标与定位

Z-FontBuilder 把 Windows 已安装的系统字体（TrueType / OpenType，经 GDI 栅格化）构建成 Z 光栅引擎认识的 `.zFont` 字形图集文件。Z 系渲染器（`Z.DrawEngine` / `TFontRaster`）在运行时加载 `.zFont` 显示文字，所以凡是需要给 Z 系程序换字体、补字号、补字符集的场景，都由这个工具出字体文件。

项目只面向 Free Pascal（FPC 3.2.2）+ Lazarus LCL（仅工作台）+ Windows GDI 构建：不提供 Delphi 工程，不依赖 Delphi、FMX、VCL 或任何 Embarcadero 运行库。

三个程序共用同一套 `Z.FontBuilder.*` 核心单元：

- `zfontbuilder-cli.exe`：控制台命令行，保留原 FMX 控制台工具兼容的 8 位置参数，并提供命名参数、字体列表、检视、探针与自检。
- `zfontbuilder-mcp.exe`：MCP（Model Context Protocol）stdio 服务，4 个工具把字体列表 / 构建 / 检视 / 自检暴露给 Agent。
- `ZFontBuilderLab.exe`：Lazarus LCL 图形工作台，等价对应原 FMX Font Builder 窗体：左侧字体列表 + 过滤框，右侧选项、预览、日志。

## 2. 目录结构

- `src/`：6 个业务单元（`Z.FontBuilder.Types` / `Charset` / `GDI` / `Core` / `JSON` / `MCP`）。
- `cli/`、`mcp/`：两个控制台工程源文件（`.lpr`）。
- `demos/lazarus/_351_ZFontBuilderLab/`：LCL 工作台，`.lfm` 窗体与 `.pas` 成对，外加 `.lpr` 工程；`demos/screenshots/` 为真实运行截图。
- `dep/`：构建 `.zFont` 所需的 Z 系运行时闭包（303 个文件），含 `Z.MemoryRaster`（`TFontRaster`、光栅、AGG、JPEG/PNG/WebP）、`Z.Core`、`Z.FastGBK` 等。
- `pmmake.pms`：PascalMake 工程脚本，三个程序全部由它生成 `.lpi` 并用 `lazbuild` 构建。
- `source-data/`：CodeBuilder 与 Pascal unit rewriter 的工程配置留档、以及构建产物与截图的清单 `manifest.json`。
- `docs/`：本设计、旧 FMX 工具对照、MCP API 与验证记录。

## 3. 构建流水线

一次构建分四步，全部在内存里完成：

1. **选项校验与字集枚举**（`Z.FontBuilder.Types` + `Charset`）
   选项记录 `TFontBuildOption`：`FontName`、`FontSize`（4..512，默认 36）、`Antialias`（默认开）、`Bold`、`Italic`、`CharsetASCII`、`CharsetGBK`、`CharsetFULL`（三者至少开一个）。
   字集枚举遍历 BMP 码点 `0..$FFFF`，逐个交给 `Z.FastGBK.IfGBKChar(c, ASCII_, GBK_, FULL_)` 判定是否收录，与原 FMX 工具完全相同的判据：
   - `ASCII` 开关：`Z.FastGBK` 的「可见字符」集合（`ucVisibled`），覆盖可见 ASCII、全角标点、CJK、假名、谚文等，实测 Tahoma 下约 6.5 万个码点；**它不是「仅 95 个字符」**。
   - `GBK` 开关：`ucVisibled` ∪ GBK 双字节码表 ∪ 中文 ASCII 符号。
   - `FULL` 开关：所有大于 `$FF` 的 BMP 码点。
   需要快速冒烟时用「快速示例 / `--sample`」：只建 `0x20..0x7E` 的 95 个可打印 ASCII 字符。

2. **逐字符 GDI 栅格化**（`Z.FontBuilder.GDI`，`TGDIGlyphRenderer`）
   - 建一个 32bpp 顶向下内存 DIB，`CreateFontIndirectW` 选字体：`lfHeight = -Round(pt × 96 / 72)`（开 AA 时再乘 4），粗体 `FW_BOLD`，斜体 `lfItalic = 1`，`ANTIALIASED_QUALITY` / `NONANTIALIASED_QUALITY`。
   - 字形单元高 `FCellH = 2 × 字号`（pt），正好是 Z 光栅字体图集的单元约定；基线按 `GetTextMetricsW` 的 ascent/descent 放到单元底部附近。
   - `TextOutW` 在 DIB 上画白字黑底，取亮度转灰度 `TMRaster`；开 AA 时 4 倍超采样后用 `Antialias32 + Scale(1/4)` 缩回目标尺寸，与旧工具同一条光栅管线。字形宽度超过单元高时裁到单元高。
   - 每个字符产出一张 `TMRaster`，交给 `TFontRaster.Add(c, raster)`。

3. **打包图集**（`dep/Z.MemoryRaster.Font.inc` 的 `TFontRaster`）
   `TFontRaster.Build(FontInfo, Size, False)` 用 MD5 对字形位图去重（空白与 `.notdef` 类字形共享同一份数据），再用矩形打包器把唯一字形排进一张灰度图集，写入字符表（每个字符的 X/Y/宽/高 指向图集）。
   因此「请求字数」与「去重后启用字数」会不同：Tahoma 16 pt 全字集约 6.5 万请求、去重后 5.3 万开启字形；这是图集内存优化，不是丢字。

4. **保存 `.zFont`**
   `ClearFragRaster` 释放中间位图，`SaveToFile` 写出 `.zFont`（Z 二进制流：字体信息串、字号、字表、灰度图集）。文件命名：

   `<字体名，空格换下划线>_[(BOLD)]<字号>[(Italic)][(ASCII)][(GBK)][(FULL)].zFont`

   例如 `Tahoma_(BOLD)18(ASCII).zFont`、`Tahoma_28(ASCII).zFont`。目标已存在且未指定 `--overwrite` 时按旧控制台工具的行为跳过（`skipped=True`）。

`FontInfo` 串规则：字体名 + AA 时追加 ` (AA)` + BOLD 时追加 `(BOLD)` + Italic 时追加 `(Italic)`，与旧工具一致（旧工具没有 Italic 选项，这是新增项）。

## 4. 各层实现

### 4.1 CLI（`cli/zfontbuilder-cli.lpr`）

- 8 位置参数兼容：`zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>`（布尔接受 `1/0/true/false/yes/no/on/off`）。
- 命名参数：`--font= --size= --out= --aa= --bold= --italic= --ascii= --gbk= --full= [--overwrite]`。
- 辅助：`--list-fonts[=filter]`、`--inspect=<file.zFont>`、`--sample`（95 字符探针）、`--selfcheck`、`--version`、`--help`。
- 普通构建结束后自动把产物读回校验一遍并打印 `verify font_info=... size=... glyphs=... atlas=WxH`。

### 4.2 MCP 服务（`mcp/zfontbuilder-mcp.lpr` + `Z.FontBuilder.MCP`）

- 纯 stdio JSON-RPC 2.0（换行分隔），协议版本 `2025-06-18`，`serverInfo.name = zfontbuilder-mcp`，版本随 `FBAppVersion`。
- 4 个工具：`fontbuilder_list_fonts`、`fontbuilder_build_font`、`fontbuilder_inspect_zfont`、`fontbuilder_selfcheck`，参数与返回详见 `docs/MCP_API.md`。
- 自带一个极简 JSON 解析器（`Z.FontBuilder.JSON`），不依赖外部库。
- 输入行首若有 BOM 或杂散字节会被剥到首个 `{` / `[` 再解析。

### 4.3 LCL 工作台（`demos/lazarus/_351_ZFontBuilderLab/`）

- 左栏：字体过滤框（子串、不区分大小写）+ `TCheckListBox` 多选字体列表 + 计数提示。
- 右栏：生成选项组（字号、抗锯齿 AA、BOLD、Italic、快速示例、ASCII / GBK / FULL、输出目录 + 浏览）、预览框（`TPaintBox` 用所选字体实时画预览串并自动缩小到框内）、构建日志。
- 按钮「生成所选字体 (.zFont)」逐个勾选字体调用 `BuildFontFile` / `BuildFontFileFromChars`（快速示例模式）；「自检」构建 95 字形探针并读回校验。
- 输出目录默认填相对目录 `Fonts`，相对路径按工作台 exe 所在目录解析；日志里只显示文件名，不显示本机绝对路径。
- 命令行开关：`--demo`（启动后自动载入并构建 Tahoma 28 pt 95 字符示例）、`--auto`（无界面自检，成功退出 0 / 失败 1）、`--version`。
- 字体列表在 GUI 里取自 LCL `Screen.Fonts`（实测 247 个家族）；CLI / MCP 走 GDI `EnumFontFamiliesExW`（同一台机器 204 个可见家族）。原因：在 LCL 进程里直接调用 `EnumFontFamiliesExW` 会卡死在这个 GDI 枚举回调上，改走 LCL 自带清单规避。

## 5. 已知边界

- 仅 Windows：字形栅格化完全依赖 GDI（`Z.FontBuilder.GDI` 整个单元用 `{$IFDEF MSWINDOWS}` 包住，非 Windows 上构建调用会抛异常）。
- 字体名必须与系统字体家族名一致（可用 `--list-fonts` 查询）；找不到字体时 GDI 会回退到系统默认字体，不报错。
- 构建速度与字号 / 字集成正比：95 字符探针亚秒级；6.5 万字符全字集单线程约 2.5 分钟（Tahoma 16 pt AA 实测 148 秒，产物约 12 MB）。
- 图集尺寸 = 去重字形数 × 单元面积经矩形打包后的外接矩形，字号越大内存占用越高（Tahoma 16 pt 全字集图集 6538 × 9288）。
- 生成 `.zFont` 只包含字形位图；字体的授权仍归字体权利人，再分发产物前请核对字体许可。