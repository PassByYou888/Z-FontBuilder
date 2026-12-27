# Z-FontBuilder 验证记录（verification）

验证日期：2026-12-27。环境：Windows 11 x64，单显示器 1920 × 1080 @ 100%，Lazarus（FPC 3.2.2，x86_64-win64），PascalMake 构建。

## 1. 构建验证

- `pmmake pmmake.pms --build`：三个工程全部成功（`builds=3 buildfailed=0`），pmmake 生成 `cli/zfontbuilder-cli.lpi`、`mcp/zfontbuilder-mcp.lpi`、`demos/lazarus/_351_ZFontBuilderLab/ZFontBuilderLab.lpi` 后由 `lazbuild` 编译。
- 产物（`demos/lazarus/Binary/`，不入库）：

  - `zfontbuilder-cli.exe`，11,501,568 字节，SHA-256 `eea8ffc5978e7a3123d07a1b128882543a7301312a7539d243decf760de067ef`
  - `zfontbuilder-mcp.exe`，11,514,368 字节，SHA-256 `98eaa22a9e3839c2f36be06d41bc0e39aae039a0cc0d0d2f8567070da35b9bc5`
  - `ZFontBuilderLab.exe`，13,724,672 字节，SHA-256 `ab2d41f90e507ebd52d5abe5b3e84ae23f98e7b4515bb315badaff3629cdbb4d`

## 2. CLI 验证

- `--version` → `Z-FontBuilder 1.0.0`，退出码 0。
- `--selfcheck` → 退出码 0：

  `selfcheck build ok: ...Tahoma_24(ASCII).zFont glyphs=95 bytes=20872`
  `selfcheck inspect ok: info=Tahoma (AA) size=24 glyphs=95 atlas=300x568`
  `selfcheck PASS`

- `--list-fonts` → 204 个可见家族，耗时约 1.2 秒。
- 命名参数 GBK 全量构建：`--font=Tahoma --size=16 --out=<目录> --aa=1 --gbk=1 --overwrite`
  → `result=ok skipped=FALSE ... glyphs=65375 bytes=12743025`，耗时 148 秒；
  `verify font_info=Tahoma (AA) size=16 glyphs=53434 atlas=6538x9288`；
  再次 `--inspect=<文件>` 得到同样的 `glyphs=53434 atlas=6538x9288`。
- 旧版 8 位置参数兼容：`Tahoma 18 <目录> 1 1 1 0 0`
  → `Tahoma_(BOLD)18(ASCII).zFont`，`glyphs=65375 bytes=16256985`，`verify font_info=Tahoma (AA)(BOLD) size=18 glyphs=53434 atlas=7293x10216`，退出码 0。
- 参数错误（如缺字体名）→ 打印用法并以退出码 1 结束。

## 3. MCP 验证（stdio JSON-RPC）

一次会话按顺序发送 `initialize`、`notifications/initialized`、`tools/list`、4 个 `tools/call`，进程退出码 0，stderr 空：

- `tools/list` → 返回 4 个工具（list_fonts / build_font / inspect_zfont / selfcheck），schema 完整。
- `fontbuilder_selfcheck` → `{"ok":true,"glyphs":95,"bytes":20872,"font_size":24,"atlas_w":300,"atlas_h":568,"selfcheck":"true"}`。
- `fontbuilder_list_fonts {"filter":"tahoma","limit":5}` → `{"count":1,"fonts":["Tahoma"]}`。
- `fontbuilder_build_font {"font":"Tahoma","size":24,"out_dir":...,"aa":true,"ascii":true,"gbk":false,"full":false,"overwrite":true,"sample":true}` → `{"ok":true,"skipped":false,"glyphs":95,"bytes":20872,"message":"built"}`，目标文件确实落盘（20,872 字节）。
- `fontbuilder_inspect_zfont` → `{"ok":true,"font_info":"Tahoma (AA)","font_size":24,"glyphs":95,"atlas_w":300,"atlas_h":568}`。

## 4. LCL 工作台验证

- `ZFontBuilderLab.exe --auto`：退出码 0，耗时约 1 秒（无界面自检）。
- `ZFontBuilderLab.exe --version`：退出码 0（GUI 子系统无控制台时不报错）。
- `ZFontBuilderLab.exe --demo`：窗口正常显示（标题「Z-FontBuilder 字体构建器」，1216 × 819 外框），自动载入 Tahoma 28 pt AA + 95 字符快速示例，构建出 `Tahoma_28(ASCII).zFont`（24,476 字节，95 字形），日志区打印 `[OK] Tahoma_28(ASCII).zFont glyphs=95 bytes=24476 built`，状态栏显示「完成 1 个字体」。
- 用窗口消息点击「自检」按钮：日志追加 `自检通过: Tahoma (AA) glyphs=95 size=24 atlas=300x568` 与 `Z-FontBuilder 1.0.0 自检通过`，状态栏「自检通过」。
- 字体列表：过滤器输入框 + `TCheckListBox`，载入 247 个字体家族（LCL `Screen.Fonts`），点击即刷新预览。
- 截图（`demos/screenshots/`，均为 `PrintWindow` 原样抓取，未 PS）：

  - `lab_demo.png`：1216 × 819，78,935 字节，SHA-256 `c8f25ff43f746950414402d27f5f2d5261554fa515415883bc352ab8a1a289ed`
  - `lab_selfcheck.png`：1216 × 819，82,040 字节，SHA-256 `74f987edb14bf28c32b905e60ee176da55cae6a28f6cccb29bdc3bf5b13b0477`

## 5. 未验证 / 已知限制

- 仅 Windows 11 x64 实机验证；Windows 10 预期可用（只用 GDI 基础 API 与 LCL），未单独实测。
- `--sample` / 95 字符探针已验证；ASCII / GBK / FULL 全量构建在 Tahoma 16 pt 上已实测通过，其他字体的全量构建未逐一验证（字体缺字时 GDI 回退到默认字形，不报错）。
- 工作台中逐个勾选多个字体批量构建、`浏览…` 目录选择框的交互未纳入自动化脚本，只验证了默认相对输出目录 `Fonts` 与「快速示例」路径。
- 斜体（Italic）选项：已验证文件名与 FontInfo 写入逻辑通过编译与代码路径，但未单独出实机构建对照。
- 高 DPI（125% / 150%）缩放下的工作台界面未实测。
- GUI 字体列表来自 LCL `Screen.Fonts`，CLI / MCP 来自 GDI `EnumFontFamiliesExW`，两处计数不同（247 对 204）属预期。
- MCP 未实现 HTTP 传输（仅 stdio），未实现资源/提示词等其它 MCP 能力。