# Z-FontBuilder 验证记录（verification）

验证日期：2026-12-27。环境：Windows 11 x64，单显示器 1920 × 1080 @ 100%，Lazarus（FPC 3.2.2，x86_64-win64），PascalMake 构建。

## 1. 构建验证

- `pmmake pmmake.pms --build --rebuild`：两个工程全部成功（`projects=2 failed=0`、`builds=2 buildfailed=0`），pmmake 生成 `cli/zfontbuilder-cli.lpi`、`mcp/zfontbuilder-mcp.lpi` 后由 `lazbuild` 编译。
- 产物（`demos/lazarus/Binary/`，不入库）：
  - `zfontbuilder-cli.exe`（console CLI）
  - `zfontbuilder-mcp.exe`（MCP stdio server）
- 仓库不再包含任何桌面界面工程、窗口设计文件或旧界面文档；桌面工作台由独立项目 **Z-FontStudio** 承接。

## 2. 锐利美化（Beautify）验证

同一字体 Tahoma 28 pt、同一 ASCII 95 字符集，用 `zfontbuilder-cli.exe` 出三份样本，再用 `TFontRaster` 光栅引擎直接 `DrawText`（原生 28 px、线性缩小到 18 px / 13 px、2 倍放大、旋转 -9°）生成对照图 `demos/screenshots/sharp_compare.png`（1520 × 1580，未修图）：

| 模式 | 参数 | 大小 | FontInfo | 图集 |
| --- | --- | --- | --- | --- |
| 新：AA + 美化（默认） | `--aa=1 --beautify=1` | 12,422 B | `Tahoma (AA) (Sharp)` | 330×648 |
| 旧 AA（回退） | `--aa=1 --beautify=0` | 24,476 B | `Tahoma (AA)` | 330×648 |
| 无 AA | `--aa=0` | 5,633 B | `Tahoma` | 329×648 |

目视对比：新路径（金色）在 18 px、13 px 线性采样下笔画边缘明显比旧 AA（粉红）清晰、无明显灰边，也不像无 AA（绿色）那样锯齿发硬；2 倍放大可见新路径过渡约 1 像素宽、字干实心。文件体积从旧 AA 的 24,476 B 降到 12,422 B（约 -49%）。CLI 自检输出已带 ` (Sharp)`：
`selfcheck inspect ok: info=Tahoma (AA) (Sharp) size=24 glyphs=95 atlas=300x568`。

## 3. 字符集（CORE）验证

- **CLI 生成 CORE 字体**：`zfontbuilder-cli.exe --font="Microsoft YaHei UI" --size=28 --out=<目录> --aa=1 --beautify=1 --overwrite`
  - 输出 `Microsoft_YaHei_UI_28(CORE).zFont`，`glyphs=22614 bytes=6455161`，耗时 73.9 秒；
  - `--inspect`：`font_info=Microsoft YaHei UI (AA) (Sharp) size=28 glyphs=21864 atlas=6805x9480`；
  - 对照旧 GBK 全量：`glyphs=51334 bytes=28182386`，耗时 308.5 秒；CORE 体积约为其 23%（-77%）。
- **成员校验**：用 `TFontRaster.ValidChar` 逐类检查读回的 CORE 字体，并用 `TFontRaster.DrawText` 生成 `demos/screenshots/core_showcase.png`（1520 × 1120，未修图）：
  - 命中（期望存在）：ASCII 18/18、中文 14/14、中文符号 19/19、全角 9/9、BMP Emoji/符号 18/18；
  - 不命中（期望省略）：假名 0/5、谚文 0/5、希腊 0/6、西里尔 0/9。
- **Emoji 格式边界**：`.zFont` 字形表是 16 位索引（`C_MAXWORD=$FFFF`），当前只能写入 BMP 字符；因此 CORE 收录的是 BMP Emoji/符号区，补充平面 Emoji（U+1F000+，如 😀 🚀）无法写入，已明确省略。

## 4. CLI 验证

- `--version` → `Z-FontBuilder 1.1.2`，退出码 0。
- `--selfcheck` → 退出码 0：
  `selfcheck build ok: ...Tahoma_24(ASCII).zFont glyphs=95 bytes=10737`
  `selfcheck inspect ok: info=Tahoma (AA) (Sharp) size=24 glyphs=95 atlas=300x568`
  `selfcheck PASS`
- `--list-fonts` → 204 个可见家族（去 `@` 竖排），耗时约 1.2 秒。
- 命名参数默认 CORE + 锐利美化：微软雅黑 UI 28 pt 实测见第 3 节。
- 旧开关兼容：`--font=Tahoma --size=24 --out=<目录> --core=0 --ascii=1 --beautify=0 --overwrite` → 95 字形、20,872 字节，`beautify=false charset_core=false`。
- 参数错误（如缺字体名）→ 打印用法并以退出码 1 结束。
- **v1.1.2 中文系统字体名**：`--font=微软雅黑 --size=20 --core=1` 直接构建成功，输出 `U5FAE_U8F6F_U96C5_U9ED1_20(CORE).zFont`（4,667,914 字节）；`--inspect` 读回 `font_info=微软雅黑 (AA) (Sharp)`、21,864 字形、atlas 5291×7112；Z-ImLang Studio 1.6.1 字体弹窗实机点击构建 CJK 40 pt 成功（9,593,720 字节）。
- **v1.1.2 MCP UTF-8**：以原始 UTF-8 字节发送 `fontbuilder_build_font {"font":"微软雅黑","size":20,"ascii":true,"core":false}`，返回 `file=...U5FAE_U8F6F_U96C5_U9ED1_20(ASCII).zFont`；此前 JSON 中的中文会变成 `?`/下划线，已由原始字节 stdio + `SetMultiByteConversionCodePage(CP_UTF8)` 修复。

## 5. MCP 验证（stdio JSON-RPC）

一次会话按顺序发送 `initialize`、`tools/list`、`tools/call`：

- `initialize` → `serverInfo = {"name":"zfontbuilder-mcp","version":"1.1.2"}`，协议 `2025-06-18`。
- `tools/list` → 4 个工具（list_fonts / build_font / inspect_zfont / selfcheck），`fontbuilder_build_font` schema 含 `beautify`、`core`。
- `fontbuilder_selfcheck` → `{"ok":true,"glyphs":95,"bytes":10737,"font_size":24,"atlas_w":300,"atlas_h":568,"selfcheck":"true"}`。
- `fontbuilder_build_font {"font":"Tahoma","size":24,"out_dir":...,"core":false,"ascii":true,"beautify":false,"overwrite":true}` → `{"ok":true,"skipped":false,"file":"...Tahoma_24(ASCII).zFont","glyphs":95,"bytes":20872,"beautify":false,"charset_core":false,"message":"built"}`，目标文件落盘（20,872 字节）。

## 6. 引擎渲染截图

- `demos/screenshots/sharp_compare.png`：1520 × 1580，339,141 字节，SHA-256 `3e12e0ca852e0f5b2da6f46da1293c18b0c22102d16fec1e30eda73ce463a3c4`。
- `demos/screenshots/core_showcase.png`：1520 × 1120，343,316 字节，SHA-256 `a273614df017e2a652b6117d3a60a023f78570647f98d6b9558412dc53220ad7`。

## 7. 未验证 / 已知限制

- 仅 Windows 11 x64 实机验证；Windows 10 预期可用（只用 GDI 基础 API）。
- CORE 只在微软雅黑 UI 28 pt 上做了完整构建与成员校验；其他中文字体的 CORE 构建未逐一实测（缺字时 GDI 会回退默认字形，不报错）。
- 旧 `GBK / FULL` 依赖 `Z.FastGBK` 字典资源，FPC 构建下未链接 `fastgbk_res.obj` 时词表可能不完整；默认与推荐路径是 CORE。
- 补充平面 Emoji（U+1F000+）受 16 位 `.zFont` 字符表限制无法写入，未支持。
- 斜体（Italic）选项：代码路径已编译，未单独出实机构建对照。
- MCP 仅实现 stdio，未实现 HTTP 传输。
- 桌面界面及交互不在本仓库，见 Z-FontStudio 的验证记录。