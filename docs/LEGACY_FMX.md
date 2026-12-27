# 旧 FMX Font Builder 对照（LEGACY_FMX）

Z-FontBuilder 是旧 Delphi FMX 原型「FMX Font Builder」的独立 Free Pascal + Lazarus LCL 重写（不含任何 Delphi 工程或 FMX 代码）。本文记录旧工具的功能、选项、文件规则，以及重写后的对应关系与差异，保证原来用它生成 `.zFont` 的使用方式可以无缝迁移。

## 1. 旧工具由两个程序组成

- **FMX_FontBuild**（窗体）：Delphi FMX 图形界面，`TDrawEngineInterface_FMX` + `TDrawEngine` 驱动预览。窗体上有：可勾选的系统字体列表 `fontListBox`（带 `FilterEdit` 子串过滤）、`sizeEdit` 字号输入、复选框 `CheckBox_AA` / `CheckBox_Bold` / `CheckBox_ASCII` / `CheckBox_GBK` / `CheckBox_FULL`、输出工作目录、预览区、「Build」按钮。
- **FMX_FONTConsoleBuild**（控制台）：真正干活的命令行工具，只接受 8 个位置参数；窗体在点击 Build 后对每个勾选的字体拼出这条命令行，用 `TCompute` 并发 `WaitShellExecute` 逐个调用。

## 2. 旧控制台的 8 个参数

`FMX_FONTConsoleBuild <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>`

- 参数个数不是 8 就直接退出（退出码 1）；`ASCII`/`GBK`/`FULL` 全关时打印提示并退出。
- 字集：遍历 `0..C_MAXWORD`（`$FFFF`），`Z.FastGBK.IfGBKChar(c, ASCII_, GBK_, FULL_)` 为真就收录。旧路径（CORE 关闭时的 `Z.FontBuilder.Charset.GenerateCharList` / `GenerateCharListEx`）保留了这条 `IfGBKChar` 判据；v1.1 新增的默认 CORE 字符集与 95 字符 ASCII 不走它。
- 渲染：`BuildFMXCharacterAsFontRaster(AA_, fontName, font_size, BOLD_, false, chars)` 逐字符用 FMX 画布画字；AA 时 4 倍超采样。之后：

  `fr.Build(fontName + if_(AA_, ' (AA)', '') + if_(BOLD_, '(BOLD)', ''), font_size, true)`
  `fr.ClearFragRaster()` → `fr.SaveToFile(savePath + 文件名)`。

- 目标文件已存在则静默跳过（不覆盖）。
- 文件名：`<字体名，空格换下划线>_[(BOLD)]<字号>[(ASCII)][(GBK)][(FULL)].zFont`。

## 3. 重写后的对应关系

- **CLI**：`zfontbuilder-cli.exe` 直接接受同样的 8 个位置参数，退出码约定一致（0 成功 / 1 失败），文件命名一致，已存在跳过行为一致（可用 `--overwrite` 强制重建）。另外提供命名参数、`--italic`、`--core`、`--beautify`、`--sample`、`--inspect`、`--list-fonts`、`--selfcheck`。
- **GUI**：Lazarus LCL 工作台 `ZFontBuilderLab.exe` 对应旧窗体：左侧字体过滤 + 勾选列表，右侧字号 / AA / 美化（锐利）/ BOLD / Italic / CORE（默认）/ ASCII / GBK / FULL / 输出目录 + 预览 + 日志。一次可勾多个字体批量构建，不需要再拼命令行去调控制台程序。
- **预览**：旧窗体用 Z.DrawEngine 的 FMX 后端画多行带颜色的字符样张；新工作台用 LCL 画布以所选字体直接画一行样张 + 一行选项说明，字号超出框宽时自动缩小。

## 4. 选项与文件规则对照

- `字号`：点值（pt），像素高按 `pt × 96 / 72` 换算；工作台限制 4..512，CLI 默认 36。
- `AA`：开 → 4 倍超采样；关 → 不超采样直接 1:1 光栅化。`FontInfo` 写 ` (AA)`。v1.1 起 AA 开启且 `Beautify` 开启（默认）时改走锐利美化：直接从 4 倍 DIB 做 4×4 盒式降采样 + S 曲线 LUT，`FontInfo` 再追加 ` (Sharp)`；`Beautify` 关时回退旧工具同款 `Antialias32 + Scale(1/4)` 路径（`--beautify=0` 可对照）。
- `BOLD`：字重 `FW_BOLD`；文件名加 `(BOLD)`，`FontInfo` 加 `(BOLD)`。
- `Italic`：**新增选项**（旧工具无）；文件名加 `(Italic)`，`FontInfo` 加 `(Italic)`。
- **CORE（v1.1 新增，默认）**：中文 U+4E00..U+9FFF + 中文标点/全角 + 95 个可打印 ASCII + 英文标点 + BMP Emoji/符号区；不含假名/谚文/希腊/西里尔；文件名加 `(CORE)`。需要更小体积时用「快速示例 / `--sample`」。
- `ASCII` / `GBK` / `FULL`：保留兼容，仅在 CORE 关闭时生效；`ASCII` 现在固定为 95 个可打印 ASCII（不再夹带全角/CJK），`GBK`/`FULL` 仍走旧 `Z.FastGBK.IfGBKChar` 判据。开关组合体现在文件名后缀里（CORE 本身已含 ASCII，因此同时开 CORE 与 ASCII 时只写 `(CORE)`）。
- 字形单元：单元高 = `2 × 字号(pt)`，基线靠近单元底部，字形超宽裁到单元高——与旧工具产出的 `.zFont` 保持同一图集布局，新老 `.zFont` 可被同一套 `TFontRaster` 读取。

## 5. 主要差异

- 不再依赖 Delphi / FMX / `Z.DrawEngine.FMXCharacterMapBuilder`：新实现用 Windows GDI 内存 DIB 直接画字，核心单元与平台界面完全解耦，CLI 与 MCP 无需任何图形库。
- 旧窗体「Build」是拼命令行并发调控制台 exe；新工作台在进程内直接调用核心 `BuildFontFile`，日志实时回显在窗口里。
- 旧工具 `TCompute` 并发多字体同时建；新工作台逐个构建（每个字体内部仍是单线程），避免多份大图集同时占内存；主进程 + 每字体独立子进程的并行方案尚未实现。
- 旧工具没有 Emoji/符号精选和锐利美化；v1.1 的 CORE 字符集与 Beautify 是 Z-FontBuilder 新增能力，旧参数仍可完全回退旧行为（`--core=0 --beautify=0`）。
- 新工作台运行在 LCL 下，字体列表用 LCL `Screen.Fonts` 枚举；旧 FMX 窗体用 `GetSystemFonts` 枚举，清单来源不同，个别隐藏/竖排字体的显示可能有细微差别。
- 旧工具的工程文件（`.dpr` / `.fmx` / `.dproj`）不随本仓库分发；Z-FontBuilder 只保留功能对照，不复用任何 FMX 代码或资源。