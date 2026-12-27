# Z-FontBuilder

> **Z 系开源项目**：纯 Free Pascal（FPC 3.2.2）+ Lazarus LCL 的 Windows 系统字体 → Z 光栅引擎 `.zFont` 字形图集构建工具，包含命令行 `zfontbuilder-cli`、MCP stdio 服务 `zfontbuilder-mcp` 与 Lazarus LCL 图形工作台 `ZFontBuilderLab`。它是旧 Delphi FMX Font Builder（Delphi/FMX 原型）的独立 Free Pascal + Lazarus LCL 重写，不依赖 Delphi、FMX 或 VCL；仓库自带 Z 系运行时闭包（`dep/`），克隆下来就能用 Lazarus + FPC 编译。

- 展示与文档：<https://zpascal.net/>
- 三套一键下载：[zpascal.net](https://zpascal.net/) · [GitHub Releases](https://github.com/PassByYou888/Z-FontBuilder/releases) · [Gitee Releases](https://gitee.com/passbyyou888/Z-FontBuilder/releases)
- 源码仓库：[GitHub @PassByYou888/Z-FontBuilder](https://github.com/PassByYou888/Z-FontBuilder) · [Gitee @passbyyou888/Z-FontBuilder](https://gitee.com/passbyyou888/Z-FontBuilder)
- 社区与共建：[Z 系共同用户邀请函](https://zpascal.net/join.html) · [邀请帖](https://zpascal.net/forum/t/12)（站内互动，不加 QQ 好友、不私聊）
- 中文版：README.md ｜ English: [README_en.md](README_en.md)

## 它能为你做什么

- **给 Z 光栅引擎做字体**：选一个已安装的系统字体，设置字号、AA（抗锯齿）、BOLD、Italic 和字符集，生成 `TFontRaster` 能直接加载的 `.zFont` 图集文件。
- **保持旧工具的习惯**：命令行兼容旧 FMX 控制台工具的 8 个位置参数，文件名规则（`Tahoma_(BOLD)18(ASCII).zFont`）、`FontInfo` 串、已存在跳过行为都一致；工作台对应旧 FMX 窗体的字体列表 / 过滤 / 选项 / 预览。
- **三种用法同一套核心**：命令行批处理、MCP 服务给 AI 客户端调用、LCL 工作台人工点选，三者共用 6 个 `Z.FontBuilder.*` 单元。
- **自带全部依赖**：`dep/` 是编译 `Z.MemoryRaster` 所需的 303 个文件闭包（Z 系基础库、光栅库、AGG、JPEG/PNG/WebP、`Z.FastGBK`），不依赖外部包或 DLL。

## 快速开始

下载 Release 里的便携包解压后，在解压目录执行（Windows 10 / 11 x64）：

```powershell
# 1) 健康自检：构建 Tahoma 24 pt AA 的 95 字形探针并读回校验
.\zfontbuilder-cli.exe --selfcheck

# 2) 用旧版 8 位置参数构建：字体名 字号 输出目录 AA BOLD ASCII GBK FULL
.\zfontbuilder-cli.exe Tahoma 28 fonts 1 0 1 0 0

# 3) 用命名参数构建（快速示例：只建 95 个可打印 ASCII 字符）
.\zfontbuilder-cli.exe --sample --font=Tahoma --size=28 --out=fonts --overwrite

# 4) 看一眼系统里有哪些字体家族 / 检视产出的文件
.\zfontbuilder-cli.exe --list-fonts=tahoma
.\zfontbuilder-cli.exe --inspect=fonts\Tahoma_28(ASCII).zFont

# 5) 图形工作台（--demo 启动后会自动建一个 95 字符示例）
.\ZFontBuilderLab.exe --demo
```

MCP 客户端配置（stdio）：

```json
{
  "mcpServers": {
    "zfontbuilder": {
      "command": "zfontbuilder-mcp.exe",
      "args": []
    }
  }
}
```

## 命令行速查

- 旧版 8 参数：`zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>`
- 命名参数：`--font= --size= --out= --aa= --bold= --italic= --ascii= --gbk= --full= [--overwrite]`
- 辅助开关：`--sample`（95 字符探针）、`--list-fonts[=filter]`、`--inspect=<file.zFont>`、`--selfcheck`、`--version`、`--help`
- 布尔值接受 `1/0/true/false/yes/no/on/off`；`--size` 合法范围 4..512；`--ascii/--gbk/--full` 至少开一个。
- 工作台开关：`--demo`（自动示例）、`--auto`（无界面自检，退出码 0/1）、`--version`。

> **字符集说明**：`ASCII` / `GBK` / `FULL` 三个开关都直接沿用 `Z.FastGBK.IfGBKChar` 的判据，覆盖的都是大字符集（Tahoma 下约 6.5 万个 BMP 码点，不是 95 个字符）。需要小体积探针请用 `--sample` 或工作台的「快速示例」。全字集单线程构建约 2.5 分钟（Tahoma 16 pt AA 实测 148 秒、约 12 MB）。

## MCP 工具

`zfontbuilder-mcp.exe` 走 stdio JSON-RPC 2.0，协议版本 `2025-06-18`，提供 4 个工具：

- `fontbuilder_list_fonts`：列出系统字体家族（可 `filter` / `limit`）
- `fontbuilder_build_font`：构建 `.zFont`（`font`、`size`、`out_dir`、`aa`、`bold`、`italic`、`ascii`、`gbk`、`full`、`overwrite`、`sample`）
- `fontbuilder_inspect_zfont`：读回 `.zFont` 元数据（字体信息、字号、字形数、图集尺寸）
- `fontbuilder_selfcheck`：95 字形探针自检

详细参数与返回 JSON 见 [docs/MCP_API.md](docs/MCP_API.md)。

## 从源码构建

需要 Lazarus（Free Pascal 3.2.2 x86_64-win64，含 `lazbuild`）与 [PascalMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake)。在仓库根目录：

```powershell
pmmake pmmake.pms --build
# 或使用仓库脚本，并显式传入 pmmake 路径
.\scripts\build.ps1 -Pmmake <pmmake.exe 路径> -Rebuild
.\scripts\smoke_test.ps1
```

`pmmake.pms` 为 `ZFontBuilderCli`、`ZFontBuilderMcp`、`ZFontBuilderLab` 生成 `.lpi` 并编译到 `demos/lazarus/Binary/`（被 `.gitignore` 排除，不入库）。所有路径均为相对路径。

## 文档导航

- [docs/DESIGN.md](docs/DESIGN.md)：系统设计、四步构建流水线、字符集语义、字形去重、性能
- [docs/LEGACY_FMX.md](docs/LEGACY_FMX.md)：旧 Delphi FMX Font Builder 的功能、8 参数、文件规则与差异对照
- [docs/MCP_API.md](docs/MCP_API.md)：MCP 协议、工具参数与示例会话
- [docs/verification.md](docs/verification.md)：构建、CLI、MCP、工作台验证记录与未验证项
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md)：平台兼容性与性能基线
- [CHANGELOG.md](CHANGELOG.md) · [llms.txt](llms.txt)
- [LICENSE_OVERVIEW.md](LICENSE_OVERVIEW.md) · [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) · [LICENSES/](LICENSES/)

## 仓库结构

- `src/`：6 个业务单元 —— `Z.FontBuilder.Types`（选项、校验、命名）、`Z.FontBuilder.Charset`（字符集枚举、95 字符探针、预览文本）、`Z.FontBuilder.GDI`（GDI 字形栅格化、系统字体枚举）、`Z.FontBuilder.Core`（构建 / 检视 / 列表门面）、`Z.FontBuilder.JSON`（极简 JSON 解析）、`Z.FontBuilder.MCP`（stdio JSON-RPC 服务）。
- `cli/zfontbuilder-cli.lpr`、`mcp/zfontbuilder-mcp.lpr`：两个控制台工程。
- `demos/lazarus/_351_ZFontBuilderLab/`：LCL 工作台，`ZFontBuilderLabForm.lfm` 与 `ZFontBuilderLabForm.pas` 成对，`ZFontBuilderLab.lpr` 为工程；`demos/screenshots/` 为真实运行截图。
- `dep/`：Z 系运行时闭包，303 个文件（195 个 `.pas`、105 个 `.inc`、2 个 `.obj`、1 个 `.RES`）。
- `pmmake.pms`：PascalMake 工程定义。
- `scripts/`：`build.ps1`（pmmake 构建封装）、`smoke_test.ps1`（CLI + MCP 冒烟）。
- `source-data/`：CodeBuilder 配置、Pascal unit rewriter 作业（路径已脱敏）、产物与截图清单 `manifest.json`。
- 根目录：`README.md`、`README_en.md`、`llms.txt`、`LICENSE`、`LICENSE_OVERVIEW.md`、`THIRD_PARTY_NOTICES.md`、`PLATFORM_COMPATIBILITY.md`、`CHANGELOG.md`、`LICENSES/`。

## 授权与法律风险自评清单

> 本清单为工程自评，不构成法律意见，也不构成权利无瑕疵担保；使用或分发前请阅读根 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

- **根许可**：GPL-3.0-or-later（见根目录 `LICENSE`）；`dep/` 中第三方组件（AGG 2.4、IJG、libwebp 派生 BSD-3-Clause、JsonDataObjects MIT、mbed TLS Blowfish Apache-2.0、FastMD5 LGPL-3.0-or-later 等）保留其原许可，已登记在 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。
- **源码再分发**：保留根 `LICENSE`、版权声明、源文件头归属与第三方许可提示；修改第三方文件须保留原声明并注明修改。
- **二进制分发**：随包附带本仓库的许可与第三方声明；生成出的 `.zFont` 只含字形位图，字体本身的再分发授权归字体权利人（如系统字体 Tahoma、微软雅黑），对外分发前请核对字体许可。
- **商业 / 闭源分发**：GPL 代码及其衍生作品不得改为闭源专有许可；须按 GPL 提供对应源码并保留归属。
- **专利与标准**：仓库许可不授予专利许可；字体栅格化与字体软件涉及的专利/许可由字体权利人管理，请自行做 FTO 评估。
- **无担保**：软件按“现状”提供，不附带适销性、特定用途适用性或不侵权担保，使用风险自担。

## 项目依赖关系

- **构建依赖**：Lazarus / Free Pascal 3.2.2（x86_64-win64）与 LCL；PascalMake（pmmake）用于生成 `.lpi` 并驱动 `lazbuild`。均不随仓库分发。
- **运行依赖**：Windows 系统库 `gdi32.dll`、`user32.dll`（字形栅格化与字体枚举）；工作台另需 LCL 运行库（随 Lazarus 安装）。
- **仓库内自带依赖**：`dep/` 闭包（303 个文件）——`Z.MemoryRaster`（`TFontRaster`、AGG 光栅、JPEG/PNG/WebP）、`Z.Core`、`Z.PascalStrings`、`Z.UPascalStrings`、`Z.UnicodeMixedLib`、`Z.FastGBK`、`Z.DrawEngine`、`Z.Geometry2D/3D`、`Z.Status`、`Z.MemoryStream` 等；`src/` 的单元以 `{$I ..\dep\Z.Define.inc}` 引入统一编译定义。
- **相关项目**：Z 系渲染与光栅库（`Z.MemoryRaster` / `Z.DrawEngine`）；`.zFont` 字体文件由 Z 系渲染器消费。构建工具 [Z-PasMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake)。旧版 Delphi FMX Font Builder 为同作者原型，不随本仓库分发。

## 技术体系构成

按项目源码文件归类：

- 工具应用体系（桌面 CLI + MCP 工作台）
- 渲染与图形体系（S09，`.zFont` 字形图集与光栅字体）
- 基础库体系（S01，Z 系基础库与 `Z.FastGBK` 字集）

## 代码量统计

- 代码行（非空、非注释）：218,925 行
- 物理行：286,210 行
- 代码文件：310 个（`.pas` / `.lpr` / `.inc`）
- 语言构成：Pascal 218,925 行（100%）
- 分量统计（代码行）：`src/` + `cli/` + `mcp/` + `demos/lazarus/_351_ZFontBuilderLab/` 1,773 行（10 个文件）；`dep/` 217,152 行（300 个 `.pas` / `.inc` 文件，另有 2 个 `.obj` 与 1 个 `.RES`）。
- 统计口径：代码行为去掉 `{ }`、`(* *)`、`//` 注释后的非空行，不统计二进制、窗体外框数据（`.lfm`）、工程描述文件（`.lpi` / `.pms`）与文档。

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。口径与 Z 系其他仓库一致：价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币），假设白天工作（不使用夜间空闲折扣），按平均失败 3 次以上保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。

- 源码规模：约 2,668,696 tokens（按 3.34 字符/token 换算）
- 假设 token 消耗：输入约 53,373,920 tokens、输出约 21,349,568 tokens
- DeepSeek（同 Z 系估算口径）：约 ¥1,056
- Claude（同 Z 系估算口径）：约 ¥2,273
- GPT（同 Z 系估算口径）：约 ¥2,273

## Demo 列表（运行截图）

以下截图为 `ZFontBuilderLab.exe` 的真实运行窗口，由 `PrintWindow` 原样抓取（Windows 11 x64、1920 × 1080 @ 100%），保存在 `demos/screenshots/`，未做任何修图。

**工作台 `--demo`**：启动后自动载入 Tahoma 28 pt AA + 95 字符快速示例，构建出 `Tahoma_28(ASCII).zFont`（24,476 字节，95 字形），日志区打印构建结果，预览区用所选字体实时预览。

![](demos/screenshots/lab_demo.png)

**工作台「自检」**：点击自检按钮后，日志追加 `自检通过: Tahoma (AA) glyphs=95 size=24 atlas=300x568`，状态栏显示「自检通过」。

![](demos/screenshots/lab_selfcheck.png)

## 关于作者

**老张（QQ: 600585）** · GitHub：[PassByYou888](https://github.com/PassByYou888)

把 Z 系里一直在用的 FMX Font Builder 独立成一个自足的纯 Free Pascal + Lazarus LCL 开源项目：核心与界面解耦，CLI、MCP、LCL 工作台共用同一套 `.zFont` 构建流水线，并把依赖闭包一起开源，克隆下来就能编译、运行、改参数。

欢迎提 Issue、PR 或直接拿去集成。采用前请务必自行编译并验证你的实际场景。

**2026**，持续维护中。