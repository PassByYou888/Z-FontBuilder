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
- `source-data/`：依赖闭包 CodeBuilder 配置、Pascal unit rewriter 的初始拆仓作业留档（路径已脱敏）、以及构建产物与截图的清单 `manifest.json`。6 个 `Z.FontBuilder.*` 业务单元依赖 Windows GDI，属平台相关库，源码唯一归口本仓库 `src/`，不再从外部共享库导出；详见 `source-data/codebuilder/README.md`。
- `docs/`：本设计、旧 FMX 工具对照、MCP API 与验证记录。

## 3. 构建流水线

一次构建分四步，全部在内存里完成：

1. **选项校验与字集枚举**（`Z.FontBuilder.Types` + `Charset`）
   选项记录 `TFontBuildOption`：`FontName`、`FontSize`（4..512，默认 36）、`Antialias`（默认开）、`Beautify`（默认开，仅 AA 开启时生效）、`Bold`、`Italic`、`CharsetASCII`、`CharsetCore`（默认开）、`CharsetGBK`、`CharsetFULL`（至少开一个字符集开关）。
   默认字符集是 **CORE**（v1.1 新增，推荐），判定全部基于纯 Unicode 码点，不依赖 GBK 字典数据：
   - `IsCoreChinese`：CJK 统一汉字 `U+4E00..U+9FFF`（约 2.1 万字，覆盖常用中文）。
   - `IsCoreSymbol`：中文标点 / 全角符号——`U+3000..303F`、`U+FF01..FF5E`、`U+FFE0..FFE6`、`U+FE30..FE4F`、常用标点 `U+2010..2027` / `U+2030..205E`、`U+2100..214F` 及 `¥ ° ± · × ÷` 等。
   - 英文：可打印 ASCII `0x20..0x7E`（95 个字符，含英文标点）。
   - `IsCoreEmoji`：BMP Emoji / 符号区——`2190..21FF`（箭头）、`2300..23FF`（杂项技术，含手表/沙漏/媒体控制）、`25A0..25FF`（几何图形）、`2600..27BF`（杂项符号 + 装饰符号）、`2B00..2BFF`（符号箭头等），另加 `© ® ™ ℹ Ⓜ ㊗ ㊙ ‼ ⁉` 等单点符号。
   - 明确省略：假名、谚文、希腊、西里尔及其他文字。
   旧开关 `ASCII / GBK / FULL` 保留兼容：
   - `ASCII`：现在固定为 95 个可打印 ASCII（`0x20..0x7E`），不再夹带全角/CJK；`--sample` 同款。
   - `GBK / FULL`：沿用 `Z.FastGBK.IfGBKChar` 判据，仅在 `CharsetCore=False` 时生效；新代码默认不再走它们。实测微软雅黑 UI 28 pt 全量 GBK 为 51,334 字形 / 28.18 MB，CORE 仅 21,864 字形 / 6.46 MB。
   - 需要快速冒烟时用「快速示例 / `--sample`」：只建 95 个可打印 ASCII 字符。

2. **逐字符 GDI 栅格化**（`Z.FontBuilder.GDI`，`TGDIGlyphRenderer`）
   - 建一个 32bpp 顶向下内存 DIB（宽 `max(2×字号×缩放, 像素高×缩放)`，高 `2×字号×缩放`），`CreateFontIndirectW` 选字体：`lfHeight = -Round(pt × 96 / 72) × 缩放`，粗体 `FW_BOLD`，斜体 `lfItalic = 1`，`ANTIALIASED_QUALITY` / `NONANTIALIASED_QUALITY`。
   - 字形单元高 `FCellH = 2 × 字号`（pt），正好是 Z 光栅字体图集的单元约定；基线按 `GetTextMetricsW` 的 ascent/descent 放到单元底部附近。
   - `TextOutW` 在 DIB 上画白字黑底，取 R 通道转灰度。
   - **旧 AA 路径（`Beautify=False`）**：4 倍超采样后用 `Antialias32`（4 邻域平滑）+ `Scale(1/4)`（双线性缩放）缩回目标尺寸；两层滤波叠加出较宽的灰边，字体放进引擎线性采样后仍显朦胧。
   - **锐利美化路径（AA + Beautify，v1.1 默认）**：不经过中间模糊，直接读取 4 倍 DIB，对每个输出像素做精确 4×4 盒式平均（真实面积覆盖率），再过 smoothstep S 曲线 LUT（`FBSharpLo=0.22`、`FBSharpHi=0.78`）：≤0.22 全透明、≥0.78 全不透明、中间平滑过渡到 0..255。边缘收窄到约 1 像素且字干保持实心，既保留抗锯齿又不产生灰雾；存进 `.zFont` 后经 Z 光栅引擎线性采样仍然清晰。
   - 每个字符产出一张 `TMRaster`，交给 `TFontRaster.Add(c, raster)`。

3. **打包图集**（`dep/Z.MemoryRaster.Font.inc` 的 `TFontRaster`）
   `TFontRaster.Build(FontInfo, Size, False)` 用 MD5 对字形位图去重（空白与 `.notdef` 类字形共享同一份数据），再用矩形打包器把唯一字形排进一张灰度图集，写入字符表（`TFontTable` 以 16 位 UTF-16 码元索引，每个字形记录 X/Y/宽/高）。
   因此「请求字数」与「去重后启用字数」会不同；这是图集内存优化，不是丢字。也正因为索引是 16 位，补充平面 Emoji（U+1F000+）无法写入当前 `.zFont` 格式。

4. **保存 `.zFont`**
   `ClearFragRaster` 释放中间位图，`SaveToFile` 写出 `.zFont`（Z 二进制流：字体信息串、字号、字表、灰度图集）。文件命名：

   `<字体名，空格换下划线>_[(BOLD)]<字号>[(Italic)][(ASCII 仅独有)][(CORE)][(GBK)][(FULL)].zFont`

   例如 `Tahoma_(BOLD)18(ASCII).zFont`、`Microsoft_YaHei_UI_28(CORE).zFont`。目标已存在且未指定 `--overwrite` 时按旧控制台工具的行为跳过（`skipped=True`）。

`FontInfo` 串规则：字体名 + AA 时追加 ` (AA)` + AA 且 Beautify 时追加 ` (Sharp)` + BOLD 时追加 `(BOLD)` + Italic 时追加 `(Italic)`。AA 与 Beautify 只写入元信息，不进文件名（与旧工具 AA 的约定一致）。

## 4. 各层实现

### 4.1 CLI（`cli/zfontbuilder-cli.lpr`）

- 8 位置参数兼容：`zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>`（布尔接受 `1/0/true/false/yes/no/on/off`）；此形式保持旧语义（CORE 关闭、Beautify 开启）。
- 命名参数：`--font= --size= --out= --aa= --beautify= --bold= --italic= --core= --ascii= --gbk= --full= [--overwrite]`；`--sharp=` 是 `--beautify=` 的别名。
- 字符集默认：命名参数未给任何字符集开关时默认 `--core=1`；显式给了 `--ascii/--gbk/--full` 但未给 `--core` 时自动关闭 CORE 走旧语义。
- 辅助：`--list-fonts[=filter]`、`--inspect=<file.zFont>`、`--sample`（95 字符探针，强制 ASCII-only、CORE 关闭）、`--selfcheck`、`--version`、`--help`。
- 普通构建结束后自动把产物读回校验一遍并打印 `verify font_info=... size=... glyphs=... atlas=WxH`；`result` 行打印 `beautify=...` 等选项。

### 4.2 MCP 服务（`mcp/zfontbuilder-mcp.lpr` + `Z.FontBuilder.MCP`）

- 纯 stdio JSON-RPC 2.0（换行分隔），协议版本 `2025-06-18`，`serverInfo.name = zfontbuilder-mcp`，版本随 `FBAppVersion`（1.1.0）。
- 4 个工具：`fontbuilder_list_fonts`、`fontbuilder_build_font`、`fontbuilder_inspect_zfont`、`fontbuilder_selfcheck`。`fontbuilder_build_font` v1.1 新增 `beautify`（默认 true）与 `core`（默认 true）；返回 JSON 增 `beautify`、`charset_core` 字段。显式传旧 `ascii/gbk/full` 而没传 `core` 时自动 `core=false`。
- 自带一个极简 JSON 解析器（`Z.FontBuilder.JSON`），不依赖外部库。
- 输入行首若有 BOM 或杂散字节会被剥到首个 `{` / `[` 再解析。

### 4.3 LCL 工作台（`demos/lazarus/_351_ZFontBuilderLab/`）

- 左栏：字体过滤框（子串、不区分大小写）+ `TCheckListBox` 多选字体列表 + 计数提示。
- 右栏：生成选项组（字号、抗锯齿 AA、美化（锐利）、BOLD、Italic、快速示例 ASCII、CORE 推荐 / ASCII / GBK / FULL、输出目录 + 浏览）、预览框（`TPaintBox` 用所选字体实时画预览串并自动缩小到框内）、构建日志。
- 默认勾选：AA、美化（锐利）、CORE；快速示例 / ASCII / GBK / FULL 默认不勾。
- 按钮「生成所选字体 (.zFont)」逐个勾选字体调用 `BuildFontFile` / `BuildFontFileFromChars`（快速示例模式）；「自检」构建 95 字形探针并读回校验。
- 输出目录默认填相对目录 `Fonts`，相对路径按工作台 exe 所在目录解析；日志里只显示文件名，不显示本机绝对路径。
- 命令行开关：`--demo`（启动后自动载入并构建 Tahoma 28 pt 95 字符示例，AA + 美化 + 快速示例）、`--auto`（无界面自检，成功退出 0 / 失败 1）、`--version`。
- 字体列表在 GUI 里取自 LCL `Screen.Fonts`（实测 247 个家族）；CLI / MCP 走 GDI `EnumFontFamiliesExW`（同一台机器 204 个可见家族）。原因：在 LCL 进程里直接调用 `EnumFontFamiliesExW` 会卡死在这个 GDI 枚举回调上，改走 LCL 自带清单规避。

## 5. 实测效果（v1.1.0）

- **锐利美化 A/B（Tahoma 28 pt，ASCII 95 字，同一字体同一字号）**：
  - AA + Beautify（新默认，`Tahoma (AA) (Sharp)`）：12,422 字节，图集 330×648；
  - 旧 AA（`--beautify=0`，`Tahoma (AA)`）：24,476 字节，图集 330×648；
  - 无 AA（`--aa=0`，`Tahoma`）：5,633 字节，图集 329×648。
  美化版把灰边收成 1 像素过渡，文件体积约降一半；在 18 px / 13 px 线性采样对照中，新路径明显比旧 AA 清晰且不产生锯齿。
- **CORE vs 旧 GBK 全量（Microsoft YaHei UI 28 pt，AA + Sharp）**：
  - CORE：22,614 个请求字符 → 21,864 个去重字形，6,455,161 字节，构建 73.9 秒，图集 6805×9480，`FontInfo = Microsoft YaHei UI (AA) (Sharp)`；
  - 旧 GBK 全量：51,334 个去重字形，28,182,386 字节，构建 308.5 秒（体积约 -77%）。
- **字符集成员验证（读回 `.zFont` 用 `ValidChar` 检查）**：ASCII 18/18、中文 14/14、中文符号 19/19、全角 9/9、BMP Emoji 符号 18/18 全部命中；假名 0/5、谚文 0/5、希腊 0/6、西里尔 0/9 全部不命中，符合 CORE 预期。

## 6. 已知边界

- 仅 Windows：字形栅格化完全依赖 GDI（`Z.FontBuilder.GDI` 整个单元用 `{$IFDEF MSWINDOWS}` 包住，非 Windows 上构建调用会抛异常）。
- 字体名必须与系统字体家族名一致（可用 `--list-fonts` 查询）；找不到字体时 GDI 会回退到系统默认字体，不报错。
- `.zFont` 字符表是 16 位索引：只能容纳 BMP 字符，BMP Emoji/符号区可用，U+1F000+ 的补充平面 Emoji 无法写入；如未来需支持需改 Z 光栅字体文件格式（另立项）。
- 旧 `GBK` / `FULL` 开关的 `IfGBKChar` 依赖 `Z.FastGBK` 字典资源；在 FPC/Lazarus 构建下没有链接 `fastgbk_res.obj` 时 GBK 词表可能不完整，因此 v1.1 起默认与推荐路径是完全不依赖它的 CORE；旧开关仅作兼容保留。
- 构建速度与字号 / 字集成正比：95 字符探针亚秒级；CORE（约 2.26 万请求）在雅黑 UI 28 pt 下约 74 秒；字号越大产物越大。
- 生成 `.zFont` 只包含字形位图；字体的授权仍归字体权利人，再分发产物前请核对字体许可。