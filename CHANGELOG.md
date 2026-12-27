# 更新日志（CHANGELOG）

本项目遵循语义化版本；版本号与 `src/Z.FontBuilder.Types.pas` 的 `FBAppVersion` 保持一致。

## v1.1.2（2026-12-27）中文系统字体名与 ASCII 安全文件名修复

### 修复

- Windows CLI 参数统一按 UTF-8 解码（`AnsiToUTF8(ParamStr(...))`）：中文系统字体名（如“微软雅黑”）可直接传给 `--font=` 或旧版位置参数，不再因 `ParamStr` 返回 CP936 ANSI 字节导致字体名乱码与 GDI 匹配失败。
- `.zFont` 磁盘文件名主 stem 改为纯 ASCII（`MakeFontFileStem`）：ASCII 字母数字及 `_ - .` 保留，空格与其他 ASCII 字符转 `_`，非 ASCII 码点按 UTF-16 码元编码为 `U<hex4>`（例如 微软雅黑 → `U5FAE_U8F6F_U96C5_U9ED1`）。原始字体族名仍完整保存在 `FontInfo`，不改变渲染语义。
- 规避 FPC 在 Windows 下 `TFileStream.Create(fmCreate)` 把非 ASCII 路径按 ANSI 处理、生成乱码文件名并在读回时找不到产物的问题；CLI 与 MCP 共用同一命名函数。
- MCP stdio 改为原始字节读写并调用 `SetMultiByteConversionCodePage(CP_UTF8)`：此前 `ReadLn(Input)` / `WriteLn(Output)` 走系统 ANSI 代码页，JSON 中的中文 `font` 名会逐字节变成 `?`，导致字体名乱码、文件名退化为下划线；现在中文 `font` 参数与返回 JSON 均保持 UTF-8。
- 兼容性：纯 ASCII 字体名（如 `Tahoma`、`Microsoft YaHei UI`）生成的文件名与 1.1.1 完全一致。

### 验证

- CLI：`--font=微软雅黑 --size=20 --core=1` 生成 `U5FAE_U8F6F_U96C5_U9ED1_20(CORE).zFont`（4,667,914 字节）；`--inspect` 读回 `font_info=微软雅黑 (AA) (Sharp)`、21,864 字形、atlas 5291×7112。
- Z-ImLang Studio 1.6.1 字体弹窗实机点击“提取为 .zFont 并应用”：成功构建并应用 `U5FAE_U8F6F_U96C5_U9ED1_40(CORE).zFont`（9,593,720 字节），状态栏回到“渲染成功”。
- MCP（原始 UTF-8 字节输入）：`fontbuilder_build_font` 以 `"font":"微软雅黑"` 构建 20 pt ASCII 成功，落盘 `U5FAE_U8F6F_U96C5_U9ED1_20(ASCII).zFont`，返回 JSON 字体路径正确。
- `scripts/smoke_test.ps1`、`--version`、MCP `initialize` 版本回读 1.1.2 通过。

## v1.1.1（2026-12-27）纯核心仓库清理

### 变更

- 从本仓库移除旧版 LCL 工作台工程、窗口设计文件、旧界面文档与旧界面截图；本仓库只保留字体构建核心、`zfontbuilder-cli` 与 `zfontbuilder-mcp`。
- 桌面图形工作台迁移到独立开源工具项目 **Z-FontStudio**；Z-FontStudio 复用本仓库的 `Z.FontBuilder.*` 核心单元并自带依赖闭包。
- 更新 `pmmake.pms`、构建脚本、README 中英文、DESIGN、verification、PLATFORM_COMPATIBILITY、llms.txt、许可说明与产物清单，清除旧界面与旧工具链引用。
- 仓库源码与工程均为纯 Free Pascal / Lazarus 工具链（`.lpr/.lpi/.pas/.inc`），不含任何 Delphi 工程或界面代码。
- 引擎功能与算法无改动：CORE 字符集、锐利美化、AA/BOLD/Italic、`.zFont` 命名规则与 CLI/MCP 接口保持兼容。

### 验证

- `pmmake pmmake.pms --build --rebuild` 两工程通过；`scripts/smoke_test.ps1` 通过。
- `zfontbuilder-cli.exe --selfcheck`、`--version`、CORE 探针与 MCP stdio 会话通过。

## v1.1.0（2026-12-27）字形锐利美化 + CORE 精简字符集

### 新增

- **锐利美化（Beautify，默认开启）**：AA 开启时直接读取 4 倍超采样 GDI DIB，做精确 4×4 盒式降采样（真实面积覆盖率），再过 smoothstep S 曲线 LUT（`FBSharpLo=0.22`、`FBSharpHi=0.78`）。边缘过渡约 1 像素且字干实心，消除灰边/朦胧，放进 Z 光栅引擎线性采样后仍清晰；`FontInfo` 追加 ` (Sharp)`。`--beautify=0` 可回退旧 AA 管线做 A/B 对照。
- **CORE 精选字符集（默认开启）**：`IsCoreChar` 纯 Unicode 判定，只收录中文 U+4E00..U+9FFF、中文标点/全角符号、95 个可打印 ASCII、英文标点、BMP Emoji/符号区；省略假名、谚文、希腊、西里尔等其他文字。微软雅黑 UI 28 pt 实测：22,614 请求 → 21,864 字形，6,455,161 字节，73.9 秒（旧 GBK 全量 51,334 字形 / 28,182,386 字节 / 308.5 秒，体积约 -77%）。
- **`.zFont` 命名新增 `(CORE)` 后缀**（同时开 CORE 与 ASCII 时只写 `(CORE)`）；`FontInfo` 记录 ` (AA)` + ` (Sharp)`。
- **CLI**：新增 `--core=`、`--beautify=`（别名 `--sharp=`）；命名参数未指定字符集时默认 `--core=1`；显式给旧开关但未给 `--core` 时自动关闭 CORE 走旧语义；8 位置参数保持旧语义（Core=false、Beautify=true）。
- **MCP**：`fontbuilder_build_font` 新增 `beautify`（默认 true）、`core`（默认 true）；返回 JSON 新增 `beautify`、`charset_core` 字段。

### 修复 / 调整

- `ASCII` 开关改为真正的 95 个可打印 ASCII（0x20..0x7E）。
- 旧 `GBK / FULL` 开关仅在 CORE 关闭时走 `IfGBKChar`，避免与 CORE 叠加时意外膨胀。
- 支持 `MakeFontBuildOptionEx(fontName, size, aa, beautify, bold, italic, ascii, core, gbk, full)` 与 `TFontBuildOption.Beautify` / `CharsetCore`；旧 `MakeFontBuildOption` 签名保持兼容（Core=false，Beautify=true）。

### 实测

- CLI `--selfcheck`：`Tahoma (AA) (Sharp)`，95 字形，10,737 字节，图集 300×568。
- Tahoma 28 pt ASCII 三路：AA+Beautify 12,422 B（330×648）/ 旧 AA 24,476 B（330×648）/ 无 AA 5,633 B（329×648）。
- CORE 成员校验：ASCII 18/18、中文 14/14、中文符号 19/19、全角 9/9、BMP Emoji 18/18 全部命中；假名/谚文/希腊/西里尔 0 命中。

## v1.0.0（2026-12-27）首个公开发布

### 新增

- 纯 Free Pascal 字体构建核心（6 个单元 `src/Z.FontBuilder.*.pas`）：选项记录、字集枚举、Windows GDI 内存 DIB 字形栅格化、`TFontRaster` 打包保存、极简 JSON 解析与 MCP stdio 服务。
- `zfontbuilder-cli.exe`：8 位置参数 + 命名参数 + 字体列表 / 检视 / 探针 / 自检。
- `zfontbuilder-mcp.exe`：MCP 协议 `2025-06-18`，4 个工具（list_fonts / build_font / inspect_zfont / selfcheck）。
- `dep/`：随仓库一起开源的 Z 系运行时闭包（303 个文件），不依赖外部包即可构建。
- `pmmake.pms`：工程的 PascalMake 定义，生成 `.lpi` 并构建到 `demos/lazarus/Binary/`。
- 工程留档 `source-data/`：CodeBuilder 配置、Pascal unit rewriter 作业（路径已脱敏）、产物与截图清单 `manifest.json`。
- 文档：`README.md`、`README_en.md`、`docs/DESIGN.md`、`docs/MCP_API.md`、`docs/verification.md`、`PLATFORM_COMPATIBILITY.md`、`LICENSE_OVERVIEW.md`、`THIRD_PARTY_NOTICES.md`、`LICENSES/`、`llms.txt`。