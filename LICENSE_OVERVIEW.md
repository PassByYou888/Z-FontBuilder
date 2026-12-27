# Z-FontBuilder 许可协议统一说明

> 适用项目：`Z-FontBuilder`（GitHub：`PassByYou888/Z-FontBuilder`，Gitee：`passbyyou888/Z-FontBuilder`）
> 版本：v1.1.0（2026-12-27）；本文件只汇总许可事实，不替代根 `LICENSE` 与第三方许可原文，也不构成法律意见。

## 1. 结论速览

- 项目定位：纯 Free Pascal（FPC）+ Lazarus LCL 的 Windows 系统字体 → Z 光栅引擎 `.zFont` 字形图集构建工具（CLI + MCP 服务 + Lazarus LCL 工作台）
- 根许可：**GPL-3.0-or-later**
- SPDX 标识：`GPL-3.0-or-later`
- 版权归属：Copyright (C) 2026 老张（PassByYou888）；第三方版权归各权利人
- 根许可全文：`LICENSE`（带项目归属头的 GPLv3 全文）
- 第三方材料登记：`THIRD_PARTY_NOTICES.md` 逐项清单 + `LICENSES/` 许可全文
- 许可结构：GPL-3.0-or-later 主许可 + 第三方组件各自许可（已登记并附全文）
- 商业分发关注度：**低–中**。运行期实际编译进产物的第三方主要为 AGG / AggPasMod（AGG 2.4 Public License）、IJG JPEG 与 libwebp 派生（BSD-3-Clause），均与 GPL 兼容并已附全文；残余边界为随 `dep/` 闭包存在但字体构建路径未调用的 `Z.Cipher.*` 历史代码。

## 2. 原创部分与许可范围

`src/Z.FontBuilder.*.pas`（6 个业务单元：Types / Charset / GDI / Core / JSON / MCP）、`cli/`、`mcp/`、`demos/lazarus/_351_ZFontBuilderLab/` 窗体与工程、`demos/screenshots/`、`scripts/`、`docs/`、`source-data/` 与根文档由作者编写，按 GPL-3.0-or-later 发布。

`dep/`（303 个文件）构成 Z 系运行时闭包（`Z.DrawEngine`、`Z.MemoryRaster.*`、`Z.Agg.*`、`Z.JLS.*`、`Z.Core.*`、`Z.FastGBK` 等）：作者原创部分同样按 GPL-3.0-or-later，第三方部分不因根 GPL 改变许可。闭包随仓库一起开源，仓库不依赖外部包即可构建。

## 3. 第三方组件与派生来源

- AGG 2.4 / AggPasMod（AGG 2.4 Public License）：`dep/Z.Agg.*`。
- pascal_jls（MIT）：`dep/Z.JLS.*`。
- CharLS 参考（BSD-3-Clause）：JPEG-LS 算术缓存逻辑参考。
- IJG JPEG（IJG License）：`dep/Z.MemoryRaster.JPEG.*.pas`。
- libwebp 派生（BSD-3-Clause，Google）：`dep/Z.MemoryRaster.WEBP.*`。
- JsonDataObjects（MIT，Andreas Hausladen）：`dep/Z.Delphi.JsonDataObjects.pas`。
- mbed TLS Blowfish 移植（Apache-2.0，ARM Limited）：`dep/Z.Cipher.imp_TBlowfish.inc`。
- FastMD5 / MD5_Transform-x64（LGPL-3.0-or-later 使用）：`dep/Z.MD5*`。

逐项范围、上游版权与修改声明见 `THIRD_PARTY_NOTICES.md`；许可全文见 `LICENSES/`（AGG-2.4、IJG、BSD-3-Clause-libwebp、Apache-2.0、MIT）。

## 4. 非代码资产与外部依赖

- `demos/screenshots/lab_demo.png`、`demos/screenshots/lab_selfcheck.png`：LCL 工作台真实运行画面的窗口截图（`PrintWindow` 原样抓取），作者制作，GPL-3.0-or-later。
- `source-data/`：CodeBuilder 与 Pascal unit rewriter 的工程配置留档（路径已脱敏）与产物清单。
- 运行期外部依赖：Windows 系统库（`gdi32.dll`、`user32.dll`）与 LCL 动态库；Lazarus/FPC 与 LCL 不随仓库分发（LCL 为 LGPL 附链接例外）。
- 被构建的系统字体（如 Tahoma、微软雅黑）属于 Windows 或各自权利人，不随仓库分发；生成的 `.zFont` 仅含字形位图，是否可再分发以字体原始许可为准。

## 5. 专利、标准与名称

- 字体轮廓/栅格技术涉及的字体软件许可与可能专利由字体权利人管理；GPLv3 仅授予著作权，不提供专利许可或 FTO。
- 「Z-FontBuilder」为项目名称；文中提及的 Windows、Lazarus、Free Pascal、Delphi、FMX 为其各自权利人商标，仅用于兼容性说明，不暗示背书或关联。

## 6. 分发义务与使用前自评

- 分发源码或二进制前：保留 `LICENSE`、版权声明与源文件头归属；随分发附带 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/` 中的第三方声明与全文；按 GPLv3 提供对应源码并沿用同一许可。
- 修改第三方文件时：保留原版权头与许可声明，并注明修改内容与日期。
- 商业分发、闭源集成前：核对第 3、4、5 节第三方条款；不得把衍生作品改为闭源专有许可。

## 7. 平台与验证范围

- Windows 10 / 11 x64（Lazarus，FPC 3.2.2）为唯一目标平台，详见 `PLATFORM_COMPATIBILITY.md` 与 `docs/verification.md`。

## 8. 维护规则

- 根 `LICENSE` 是根许可的唯一权威文本；本文件只做汇总，冲突时以根许可与第三方原文为准。
- 新增或升级第三方代码、资源时，同步更新 `THIRD_PARTY_NOTICES.md`、`LICENSES/`、源文件头与本文件。
- 修改本文件须更新整理日期与版本号。

## 9. 声明

本文件不构成法律意见，不提供专利 FTO 分析，也不构成权利无瑕疵担保。采用前请按自身使用场景核对全部许可原文；有商业或合规疑问时咨询专业律师。