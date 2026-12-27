# Z-FontBuilder

> **Z 系开源项目**：纯 Free Pascal（FPC 3.2.2）编写的 Windows 系统字体 → Z 光栅引擎 `.zFont` 字形图集构建核心，提供命令行 `zfontbuilder-cli` 与 MCP stdio 服务 `zfontbuilder-mcp`。仓库自带 Z 系运行时闭包（`dep/`），克隆下来即可用 Lazarus + FPC 编译；桌面图形工作台见独立工具项目 **Z-FontStudio**。

- 展示与文档：<https://zpascal.net/>
- 三套一键下载：[zpascal.net](https://zpascal.net/) · [GitHub Releases](https://github.com/PassByYou888/Z-FontBuilder/releases) · [Gitee Releases](https://gitee.com/passbyyou888/Z-FontBuilder/releases)
- 源码仓库：[GitHub @PassByYou888/Z-FontBuilder](https://github.com/PassByYou888/Z-FontBuilder) · [Gitee @passbyyou888/Z-FontBuilder](https://gitee.com/passbyyou888/Z-FontBuilder)
- 桌面工作台：[Z-FontStudio](https://github.com/PassByYou888/Z-FontStudio)（独立开源项目，面向人类、CLI 与 AI）
- 中文版：README.md ｜ English: [README_en.md](README_en.md)

## 它能为你做什么

- **给 Z 光栅引擎做字体**：选择一个已安装的系统字体，设置字号、AA、锐利美化、BOLD、Italic 和字符集，生成 `TFontRaster` 能直接加载的 `.zFont` 字形图集。
- **边缘锐利清晰**：AA 开启且美化开启时（默认），从 4 倍超采样 DIB 做精确 4×4 盒式降采样，再过 smoothstep S 曲线 LUT 收紧边缘（`FontInfo` 追加 ` (Sharp)`），消除灰边/朦胧；被光栅引擎线性采样后仍然清晰。
- **精简 CORE 字符集（默认）**：只生成中文（U+4E00..U+9FFF）+ 中文符号/全角 + 英文 95 字符 + 英文符号 + BMP Emoji 符号区，省略假名、谚文、希腊、西里尔等其他文字，字体文件与内存占用大幅下降。微软雅黑 UI 28 pt 实测约 6.46 MB，旧 GBK 全量约 28.18 MB（约 -77%）。
- **两种程序入口，同一套核心**：`zfontbuilder-cli.exe` 给命令行批处理，`zfontbuilder-mcp.exe` 给 AI / MCP 客户端；二者共用 6 个 `Z.FontBuilder.*` 单元。
- **自带全部依赖**：`dep/` 是编译所需 Z 系运行时闭包（303 个文件），不依赖外部包或 DLL。
- **纯 FPC / Lazarus 工具链**：项目只包含 `.lpr/.lpi` 与 `.pas/.inc`，不含任何 Delphi 工程或界面代码。

## 快速开始

下载 Release 便携包解压后执行（Windows 10 / 11 x64）：

```powershell
# 1) 健康自检：构建 Tahoma 24 pt AA 锐利探针并读回校验
.\zfontbuilder-cli.exe --selfcheck

# 2) 默认 CORE 字符集 + 锐利美化构建中文系统字体（示例：微软雅黑 UI 28 pt）
.\zfontbuilder-cli.exe --font="Microsoft YaHei UI" --size=28 --out=fonts --aa=1 --beautify=1 --overwrite

# 3) 快速示例（只建 95 个可打印 ASCII 字符，用于冒烟）
.\zfontbuilder-cli.exe --sample --font=Tahoma --size=28 --out=fonts --overwrite

# 4) 旧版 8 位置参数：字体名 字号 输出目录 AA BOLD ASCII GBK FULL
.\zfontbuilder-cli.exe Tahoma 28 fonts 1 0 1 0 0

# 5) 查看系统字体 / 检视产物
.\zfontbuilder-cli.exe --list-fonts=tahoma
.\zfontbuilder-cli.exe --inspect=fonts\Tahoma_28(ASCII).zFont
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
- 命名参数：`--font= --size= --out= --aa= --beautify= --bold= --italic= --core= --ascii= --gbk= --full= [--overwrite]`（`--sharp=` 是 `--beautify=` 的别名）
- 辅助开关：`--sample`（95 字符探针）、`--list-fonts[=filter]`、`--inspect=<file.zFont>`、`--selfcheck`、`--version`、`--help`
- 布尔值接受 `1/0/true/false/yes/no/on/off`；`--size` 合法范围 4..512。命名参数未指定任何字符集开关时默认 `--core=1`；显式给出旧开关（`--ascii/--gbk/--full`）但未给 `--core` 时按旧语义自动把 CORE 关掉。
- 输出文件名主 stem 为纯 ASCII：字母数字与 `_ - .` 保留，空格和其他 ASCII 字符转 `_`，非 ASCII 码点编为 `U<hex4>`（例如 `--font=微软雅黑` → `U5FAE_U8F6F_U96C5_U9ED1_40(CORE).zFont`）；原始字体家族名完整写入 `FontInfo`。

> **字符集说明**
> - **CORE（默认）**：中文 U+4E00..U+9FFF + 中文标点/全角符号 + 可打印 ASCII 0x20..0x7E + 英文标点 + BMP Emoji/符号区（箭头、杂项技术、几何图形、杂项符号、装饰符号、符号箭头等），不含假名/谚文/希腊/西里尔等其他文字。微软雅黑 UI 28 pt 实测：22,614 个请求字符 → 21,864 个去重字形，6,455,161 字节，73.9 秒。
> - **ASCII**：95 个可打印 ASCII（0x20..0x7E）；`--sample` 同款。
> - **GBK / FULL（旧）**：仅在 CORE 关闭时生效，保留给旧命令行兼容。
> - **Emoji 格式边界**：`.zFont` 字符表使用 16 位 UTF-16 索引（0..0xFFFF），只能存放 BMP 符号区 Emoji；补充平面 Emoji（U+1F000+，如 😀 🚀）当前格式无法索引。

## MCP 工具

`zfontbuilder-mcp.exe` 走 stdio JSON-RPC 2.0，协议版本 `2025-06-18`，提供 4 个工具：

- `fontbuilder_list_fonts`：列出系统字体家族（可 `filter` / `limit`）
- `fontbuilder_build_font`：构建 `.zFont`（`font`、`size`、`out_dir`、`aa`、`beautify`、`bold`、`italic`、`core`、`ascii`、`gbk`、`full`、`overwrite`、`sample`）；默认 `core=true`、`beautify=true`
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

`pmmake.pms` 为 `ZFontBuilderCli`、`ZFontBuilderMcp` 生成 `.lpi` 并编译到 `demos/lazarus/Binary/`（被 `.gitignore` 排除，不入库）。所有路径均为相对路径。

## 文档导航

- [docs/DESIGN.md](docs/DESIGN.md)：系统设计、四步构建流水线、字符集语义、字形去重、性能
- [docs/MCP_API.md](docs/MCP_API.md)：MCP 协议、工具参数与示例会话
- [docs/verification.md](docs/verification.md)：构建、CLI、MCP 与引擎验证记录
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md)：平台兼容性与性能基线
- [CHANGELOG.md](CHANGELOG.md) · [llms.txt](llms.txt)
- [LICENSE_OVERVIEW.md](LICENSE_OVERVIEW.md) · [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) · [LICENSES/](LICENSES/)

## 仓库结构

- `src/`：6 个业务单元 —— `Z.FontBuilder.Types`（选项、校验、命名）、`Z.FontBuilder.Charset`（CORE 判定、字符集枚举、95 字符探针、预览文本）、`Z.FontBuilder.GDI`（GDI 字形栅格化、锐利化降采样与 S 曲线 LUT、系统字体枚举）、`Z.FontBuilder.Core`（构建 / 检视 / 列表门面）、`Z.FontBuilder.JSON`（极简 JSON 解析）、`Z.FontBuilder.MCP`（stdio JSON-RPC 服务）。
- `cli/zfontbuilder-cli.lpr`、`mcp/zfontbuilder-mcp.lpr`：两个控制台工程。
- `dep/`：Z 系运行时闭包，303 个文件（195 个 `.pas`、105 个 `.inc`、2 个 `.obj`、1 个 `.RES`）。
- `pmmake.pms`：PascalMake 工程定义。
- `scripts/`：`build.ps1`（pmmake 构建封装）、`smoke_test.ps1`（CLI + MCP 冒烟）。
- `source-data/`：依赖闭包导出的 CodeBuilder 配置、Pascal unit rewriter 初始拆仓作业（路径已脱敏）、产物与截图清单 `manifest.json`；`src/` 业务单元直接归口本仓库（平台相关库不寄放外部共享库），说明见 `source-data/codebuilder/README.md`。
- `demos/screenshots/`：引擎渲染验证图（`sharp_compare.png`、`core_showcase.png`）。
- 根目录：`README.md`、`README_en.md`、`llms.txt`、`LICENSE`、`LICENSE_OVERVIEW.md`、`THIRD_PARTY_NOTICES.md`、`PLATFORM_COMPATIBILITY.md`、`CHANGELOG.md`、`LICENSES/`。

## 项目状态与边界

- 目标平台：Windows 10 / 11 x64；Windows 11 x64 已实测，Windows 10 预期可用。非 Windows 平台不支持字形构建（依赖 Windows GDI）。
- 桌面图形界面不在本仓库内：请使用独立开源工具 **Z-FontStudio**（Lazarus LCL，`Z-FontStudio.exe`）。
- 生成的 `.zFont` 只包含字形位图；字体授权仍归字体权利人，再分发前请核对字体许可。
- 本项目采用 GPL-3.0-or-later 许可证，详见 [LICENSE](LICENSE) 与 [LICENSE_OVERVIEW.md](LICENSE_OVERVIEW.md)。

## 验证渲染图

以下为 `TFontRaster` 光栅引擎直接读取 `.zFont` 后渲染的真实输出（未修图）：

`sharp_compare.png`：锐利美化 A/B 对照（新 AA + 美化 / 旧 AA / 无 AA，原生、缩小、放大、旋转）：

![Sharp beautify comparison](demos/screenshots/sharp_compare.png)

`core_showcase.png`：CORE 字符集展示（中文、中文符号、英文、英文符号、BMP Emoji）：

![CORE charset showcase](demos/screenshots/core_showcase.png)

## 关于作者

老张（PassByYou888），Z 系开源项目作者。欢迎 Issue / PR；采用前请自行编译验证。

Copyright (C) 2026 老张 (PassByYou888)。GPL-3.0-or-later。