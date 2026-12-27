# Z-FontBuilder 验证记录（verification）

验证日期：2026-12-27。环境：Windows 11 x64，单显示器 1920 × 1080 @ 100%，Lazarus（FPC 3.2.2，x86_64-win64），PascalMake 构建。

## 1. 构建验证

- `pmmake pmmake.pms --build --rebuild`：三个工程全部成功（`projects=3 failed=0`、`builds=3 buildfailed=0`），pmmake 生成 `cli/zfontbuilder-cli.lpi`、`mcp/zfontbuilder-mcp.lpi`、`demos/lazarus/_351_ZFontBuilderLab/ZFontBuilderLab.lpi` 后由 `lazbuild` 编译。
- 产物（`demos/lazarus/Binary/`，不入库）：

  - `zfontbuilder-cli.exe`，11,504,128 字节，SHA-256 `0bf8c0d3b1193c482d39bc9bb75d12ab1c29cf6d24635fc92e5cfe82848029af`
  - `zfontbuilder-mcp.exe`，11,517,440 字节，SHA-256 `ae6078f8aae05f91d8f362bdcd9078a2512ac17c91e4df52c334cd76763055be`
  - `ZFontBuilderLab.exe`，13,727,744 字节，SHA-256 `966625fd17f10f99c415ba3a905a0d31afe0d1b4aeb313ac8525334bda44f5ba`

## 2. 锐利美化（Beautify）验证

同一字体 Tahoma 28 pt、同一 ASCII 95 字符集，用 `zfontbuilder-cli.exe` 出三份样本，再用 `TFontRaster` 光栅引擎直接 `DrawText`（原生 28 px、线性缩小到 18 px / 13 px、2 倍放大、旋转 -9°）生成对照图 `demos/screenshots/sharp_compare.png`（1520 × 1580，未修图）：

| 模式 | 参数 | 落盘文件 | 大小 | FontInfo | 图集 |
| --- | --- | --- | --- | --- | --- |
| 新：AA + 美化（默认） | `--aa=1 --beautify=1` | `Tahoma_28(ASCII).zFont` | 12,422 B | `Tahoma (AA) (Sharp)` | 330×648 |
| 旧 AA（回退） | `--aa=1 --beautify=0` | `Tahoma_28(ASCII).zFont` | 24,476 B | `Tahoma (AA)` | 330×648 |
| 无 AA | `--aa=0` | `Tahoma_28(ASCII).zFont` | 5,633 B | `Tahoma` | 329×648 |

目视对比：新路径（金色）在 18 px、13 px 线性采样下笔画边缘明显比旧 AA（粉红）清晰、无明显灰边，也不像无 AA（绿色）那样锯齿发硬；2 倍放大可见新路径过渡约 1 像素宽、字干实心。文件体积从旧 AA 的 24,476 B 降到 12,422 B（约 -49%）。

CLI 自检输出已带 ` (Sharp)`：
`selfcheck inspect ok: info=Tahoma (AA) (Sharp) size=24 glyphs=95 atlas=300x568`。

## 3. 字符集（CORE）验证

- **CLI 生成 CORE 字体**：`zfontbuilder-cli.exe --font="Microsoft YaHei UI" --size=28 --out=<目录> --aa=1 --beautify=1 --overwrite`
  - 输出 `Microsoft_YaHei_UI_28(CORE).zFont`，`glyphs=22614 bytes=6455161`，耗时 73.9 秒；
  - `--inspect`：`font_info=Microsoft YaHei UI (AA) (Sharp) size=28 glyphs=21864 atlas=6805x9480`；
  - 对照旧 GBK 全量：`glyphs=51334 bytes=28182386`，耗时 308.5 秒；CORE 体积约为其 23%（-77%）。
- **成员校验**：用 `TFontRaster.ValidChar` 逐类检查读回的 CORE 字体，并用 `TFontRaster.DrawText` 生成 `demos/screenshots/core_showcase.png`（1520 × 1120，未修图）：
  - 命中（期望存在）：ASCII 18/18、中文 14/14、中文符号 19/19、全角 9/9、BMP Emoji/符号 18/18；
  - 不命中（期望省略）：假名 0/5、谚文 0/5、希腊 0/6、西里尔 0/9；
  - 汇总：`present_ascii=18 present_cjk=14 present_symbols=28 present_emoji=18 omitted_script_hits=0`。
  - 展示图内可见：中文/中文标点、英文/英文标点、全角、BMP Emoji 行均清晰锐利；被省略文字行在图中为空白（验证其不在图集内），小字 14 px 与旋转行同样清晰。
- **Emoji 格式边界**：`.zFont` 字形表是 16 位索引（`C_MAXWORD=$FFFF`），当前只能写入 BMP 字符；因此 CORE 收录的是 BMP Emoji/符号区（★☆♥♠♣♦♪♫☀☁☎✉❤☺✓✈←↑→↓⌚⌛⏰⏳⏸▶◀⚡✅✨❌❓❗➕➖⬛⭐ 等），补充平面 Emoji（U+1F000+，如 😀 🚀）无法写入，已明确省略。

## 4. CLI 验证

- `--version` → `Z-FontBuilder 1.1.0`，退出码 0。
- `--selfcheck` → 退出码 0：

  `selfcheck build ok: ...Tahoma_24(ASCII).zFont glyphs=95 bytes=10737`
  `selfcheck inspect ok: info=Tahoma (AA) (Sharp) size=24 glyphs=95 atlas=300x568`
  `selfcheck PASS`

- `--list-fonts` → 204 个可见家族（去 `@` 竖排），耗时约 1.2 秒。
- 命名参数默认 CORE + 锐利美化：微软雅黑 UI 28 pt 实测见第 3 节。
- 旧开关兼容：`--font=Tahoma --size=24 --out=<目录> --core=0 --ascii=1 --beautify=0 --overwrite` → 95 字形、20,872 字节（与 1.0.0 旧 AA ASCII 一致），`beautify=false charset_core=false`。
- 参数错误（如缺字体名）→ 打印用法并以退出码 1 结束。

## 5. MCP 验证（stdio JSON-RPC）

一次会话按顺序发送 `initialize`、`tools/list`、`tools/call`：

- `initialize` → `serverInfo = {"name":"zfontbuilder-mcp","version":"1.1.0"}`，协议 `2025-06-18`。
- `tools/list` → 4 个工具（list_fonts / build_font / inspect_zfont / selfcheck），`fontbuilder_build_font` schema 含 `beautify`、`core`。
- `fontbuilder_selfcheck` → `{"ok":true,"glyphs":95,"bytes":10737,"font_size":24,"atlas_w":300,"atlas_h":568,"selfcheck":"true"}`。
- `fontbuilder_build_font {"font":"Tahoma","size":24,"out_dir":...,"core":false,"ascii":true,"beautify":false,"overwrite":true}` → `{"ok":true,"skipped":false,"file":"...Tahoma_24(ASCII).zFont","glyphs":95,"bytes":20872,"beautify":false,"charset_core":false,"message":"built"}`，目标文件落盘（20,872 字节）。

## 6. LCL 工作台验证

- `ZFontBuilderLab.exe --auto`：退出码 0（无界面自检）。
- `ZFontBuilderLab.exe --demo`：窗口正常显示（1216 × 819），新增的「美化（锐利）」（默认勾选）与「中文+符号+Emoji（CORE 推荐）」（默认勾选）布局无重叠；自动载入 Tahoma 28 pt AA + 美化 + 95 字符快速示例，构建出 `Tahoma_28(ASCII).zFont`（12,422 字节，95 字形），日志打印 `[OK] Tahoma_28(ASCII).zFont glyphs=95 bytes=12422 built`，状态栏显示「完成 1 个字体」。
- 用窗口消息点击「自检」按钮：日志追加 `自检通过: Tahoma (AA) (Sharp) glyphs=95 size=24 atlas=300x568` 与 `Z-FontBuilder 1.1.0 自检通过`，状态栏「自检通过」。
- 字体列表：过滤器输入框 + `TCheckListBox`，载入 247 个字体家族（LCL `Screen.Fonts`），点击即刷新预览。
- 截图（`demos/screenshots/`，均为 `PrintWindow` / `TMRaster.SaveToFile` 原样输出，未 PS，未修图）：
  - `lab_demo.png`：1216 × 819，81,950 字节，SHA-256 `cdeeed4ce41be1fdd29ff5775588bd6e232e4a720085a6eeedea43ea4f862c82`
  - `lab_selfcheck.png`：1216 × 819，85,225 字节，SHA-256 `a4500d4ced2b9d555cec095878189a56171186c5131a5e62d30302e9c817b581`
  - `sharp_compare.png`：1520 × 1580，339,141 字节，SHA-256 `3e12e0ca852e0f5b2da6f46da1293c18b0c22102d16fec1e30eda73ce463a3c4`
  - `core_showcase.png`：1520 × 1120，343,316 字节，SHA-256 `a273614df017e2a652b6117d3a60a023f78570647f98d6b9558412dc53220ad7`

## 7. 未验证 / 已知限制

- 仅 Windows 11 x64 实机验证；Windows 10 预期可用（只用 GDI 基础 API 与 LCL），未单独实测。
- CORE 只在微软雅黑 UI 28 pt 上做了完整构建与成员校验；其他中文字体的 CORE 构建未逐一实测（缺字时 GDI 会回退默认字形，不报错）。
- 旧 `GBK / FULL` 开关依赖 `Z.FastGBK` 字典资源，FPC 构建下未链接 `fastgbk_res.obj` 时 GBK 词表可能不完整；v1.1 默认与推荐路径是 CORE，旧开关不再作为主路径验证。
- 补充平面 Emoji（U+1F000+）受 16 位 `.zFont` 字符表限制无法写入，未支持。
- 工作台中逐个勾选多个字体批量构建、`浏览…` 目录选择框的交互未纳入自动化脚本，只验证了默认相对输出目录 `Fonts`、快速示例与自检路径。
- 斜体（Italic）选项：代码路径已编译，未单独出实机构建对照。
- 高 DPI（125% / 150%）缩放下的工作台界面未实测。
- GUI 字体列表来自 LCL `Screen.Fonts`，CLI / MCP 来自 GDI `EnumFontFamiliesExW`，两处计数不同（247 对 204）属预期。
- MCP 未实现 HTTP 传输（仅 stdio），未实现资源/提示词等其它 MCP 能力。
- 工作台主进程 + 每字体独立子进程的并行构建机制尚未实现；当前仍是单进程逐字体构建（规避 GDI DC 多线程限制的并行方案留待后续版本）。