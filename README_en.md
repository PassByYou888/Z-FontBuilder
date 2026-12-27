# Z-FontBuilder

> **A Z-Series open-source project**: a pure Free Pascal (FPC 3.2.2) + Lazarus LCL tool that turns installed Windows system fonts into `.zFont` glyph atlases for the Z raster engine. It ships a console CLI (`zfontbuilder-cli`), an MCP stdio server (`zfontbuilder-mcp`) and a Lazarus LCL workbench (`ZFontBuilderLab`). It is an independent Free Pascal + Lazarus LCL rewrite of the legacy Delphi FMX Font Builder and does not depend on Delphi, FMX or VCL; the repository bundles the whole Z runtime closure (`dep/`) so it builds out of the box with Lazarus + FPC.

- Showcase & docs: <https://zpascal.net/>
- Downloads: [zpascal.net](https://zpascal.net/) · [GitHub Releases](https://github.com/PassByYou888/Z-FontBuilder/releases) · [Gitee Releases](https://gitee.com/passbyyou888/Z-FontBuilder/releases)
- Source: [GitHub @PassByYou888/Z-FontBuilder](https://github.com/PassByYou888/Z-FontBuilder) · [Gitee @passbyyou888/Z-FontBuilder](https://gitee.com/passbyyou888/Z-FontBuilder)
- Community: [Z-Series invitation](https://zpascal.net/join.html) · [forum thread](https://zpascal.net/forum/t/12)
- English: README_en.md | 中文版：[README.md](README.md)

## What it does for you

- **Fonts for the Z raster engine**: pick an installed system font, choose point size, antialias (AA), BOLD, Italic and charsets, and get a `.zFont` glyph atlas that `TFontRaster` can load directly.
- **Same habits as the old tool**: the CLI accepts the legacy 8 positional arguments, and keeps the file naming rule (`Tahoma_(BOLD)18(ASCII).zFont`), the `FontInfo` string and the skip-if-exists behaviour. The workbench mirrors the old FMX form: font list, filter, options and preview.
- **One core, three front ends**: batch CLI, MCP server for AI clients, and the LCL workbench all share the same six `Z.FontBuilder.*` units.
- **Dependencies included**: `dep/` is the 303-file closure needed to compile `Z.MemoryRaster` (Z base units, raster library, AGG, JPEG/PNG/WebP, `Z.FastGBK`). No external packages or DLLs.

## Quick start

Unzip the portable package from the Releases page and run (Windows 10 / 11 x64):

```powershell
# 1) Health check: build a Tahoma 24 pt AA 95-glyph probe and read it back
.\zfontbuilder-cli.exe --selfcheck

# 2) Legacy 8 positional args: fontName fontSize savePath AA BOLD ASCII GBK FULL
.\zfontbuilder-cli.exe Tahoma 28 fonts 1 0 1 0 0

# 3) Named flags (quick sample: 95 printable ASCII glyphs only)
.\zfontbuilder-cli.exe --sample --font=Tahoma --size=28 --out=fonts --overwrite

# 4) List font families / inspect a built file
.\zfontbuilder-cli.exe --list-fonts=tahoma
.\zfontbuilder-cli.exe --inspect=fonts\Tahoma_28(ASCII).zFont

# 5) GUI workbench (--demo builds a 95-glyph sample right after start)
.\ZFontBuilderLab.exe --demo
```

MCP client configuration (stdio):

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

## CLI cheat sheet

- Legacy form: `zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>`
- Named flags: `--font= --size= --out= --aa= --bold= --italic= --ascii= --gbk= --full= [--overwrite]`
- Helpers: `--sample` (95-glyph probe), `--list-fonts[=filter]`, `--inspect=<file.zFont>`, `--selfcheck`, `--version`, `--help`
- Booleans accept `1/0/true/false/yes/no/on/off`; `--size` range is 4..512; at least one of `--ascii/--gbk/--full` must be on.
- Workbench switches: `--demo` (auto sample), `--auto` (headless self-check, exit code 0/1), `--version`.

> **Charset note**: the `ASCII` / `GBK` / `FULL` switches follow `Z.FastGBK.IfGBKChar` exactly; all of them cover large sets (about 65k BMP code points for Tahoma, not 95 characters). Use `--sample` or the workbench "quick sample" for a small probe. A full-set single-threaded build takes about 2.5 minutes (Tahoma 16 pt AA: 148 s, about 12 MB).

## MCP tools

`zfontbuilder-mcp.exe` speaks stdio JSON-RPC 2.0, protocol version `2025-06-18`, with four tools:

- `fontbuilder_list_fonts`: list system font families (optional `filter` / `limit`)
- `fontbuilder_build_font`: build a `.zFont` (`font`, `size`, `out_dir`, `aa`, `bold`, `italic`, `ascii`, `gbk`, `full`, `overwrite`, `sample`)
- `fontbuilder_inspect_zfont`: read back `.zFont` metadata (font info, size, glyph count, atlas size)
- `fontbuilder_selfcheck`: 95-glyph probe self-check

Full parameters and response JSON: [docs/MCP_API.md](docs/MCP_API.md).

## Build from source

Requires Lazarus (Free Pascal 3.2.2 x86_64-win64 with `lazbuild`) and [PascalMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake). From the repository root:

```powershell
pmmake pmmake.pms --build
# or the bundled helper, passing the pmmake path explicitly
.\scripts\build.ps1 -Pmmake <path-to-pmmake.exe> -Rebuild
.\scripts\smoke_test.ps1
```

`pmmake.pms` generates the `.lpi` files for `ZFontBuilderCli`, `ZFontBuilderMcp` and `ZFontBuilderLab` and compiles them into `demos/lazarus/Binary/` (ignored by `.gitignore`). All paths are relative.

## Documentation map

- [docs/DESIGN.md](docs/DESIGN.md): design, four-step build pipeline, charset semantics, glyph dedup, performance
- [docs/LEGACY_FMX.md](docs/LEGACY_FMX.md): legacy Delphi FMX Font Builder features, 8 args, file rules and differences
- [docs/MCP_API.md](docs/MCP_API.md): MCP protocol, tool parameters and sample session
- [docs/verification.md](docs/verification.md): build, CLI, MCP and workbench verification records, plus untested items
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md) · [CHANGELOG.md](CHANGELOG.md) · [llms.txt](llms.txt)
- [LICENSE_OVERVIEW.md](LICENSE_OVERVIEW.md) · [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) · [LICENSES/](LICENSES/)

## Repository layout

- `src/`: six business units — `Z.FontBuilder.Types` (options, validation, naming), `Z.FontBuilder.Charset` (charset enumeration, 95-char probe, preview text), `Z.FontBuilder.GDI` (GDI glyph rasterizer, system font enumeration), `Z.FontBuilder.Core` (build / inspect / list facade), `Z.FontBuilder.JSON` (minimal JSON parser), `Z.FontBuilder.MCP` (stdio JSON-RPC server).
- `cli/zfontbuilder-cli.lpr`, `mcp/zfontbuilder-mcp.lpr`: the two console programs.
- `demos/lazarus/_351_ZFontBuilderLab/`: LCL workbench with paired `ZFontBuilderLabForm.lfm` / `.pas` and the `.lpr` project; `demos/screenshots/` holds real run captures.
- `dep/`: Z runtime closure, 303 files (195 `.pas`, 105 `.inc`, 2 `.obj`, 1 `.RES`).
- `pmmake.pms`: PascalMake project definition.
- `scripts/`: `build.ps1` (pmmake wrapper), `smoke_test.ps1` (CLI + MCP smoke test).
- `source-data/`: CodeBuilder config, Pascal unit rewriter job (paths sanitised), artifact and screenshot manifest `manifest.json`.

## License risk self-assessment

> Engineering self-assessment only; not legal advice and no warranty of clean title. Read the root `LICENSE`, `THIRD_PARTY_NOTICES.md` and `LICENSES/` before use or redistribution.

- **Root license**: GPL-3.0-or-later (see `LICENSE`). Third-party components in `dep/` (AGG 2.4, IJG, libwebp derivative BSD-3-Clause, JsonDataObjects MIT, mbed TLS Blowfish Apache-2.0, FastMD5 LGPL-3.0-or-later, ...) keep their own licenses, listed in `THIRD_PARTY_NOTICES.md` and `LICENSES/`.
- **Source redistribution**: keep the root `LICENSE`, copyright notices, file headers and third-party notices; if you modify third-party files, keep their headers and state the changes.
- **Binary distribution**: ship the license and third-party notices with the binaries. A generated `.zFont` contains glyph bitmaps only; redistribution rights for the typeface belong to the font owner (e.g. Tahoma, Microsoft YaHei), so check the font license before redistributing atlases.
- **Commercial / closed-source use**: GPL code and derivatives cannot be relicensed as proprietary; provide corresponding source under GPL and keep attribution.
- **Patents and standards**: the license grants no patent rights; font rasterisation and font software patents/licenses are managed by font owners — do your own FTO assessment.
- **No warranty**: provided "as is", without warranty of merchantability, fitness for a particular purpose or non-infringement.

## Dependencies and related projects

- **Build dependencies**: Lazarus / Free Pascal 3.2.2 (x86_64-win64) and LCL; PascalMake (pmmake) to generate `.lpi` files and drive `lazbuild`. None are bundled.
- **Runtime dependencies**: Windows `gdi32.dll` and `user32.dll` (glyph rasterisation and font enumeration); the workbench also needs the LCL runtime installed with Lazarus.
- **Bundled in-repo dependencies**: `dep/` (303 files) — `Z.MemoryRaster` (`TFontRaster`, AGG rasteriser, JPEG/PNG/WebP), `Z.Core`, `Z.PascalStrings`, `Z.UPascalStrings`, `Z.UnicodeMixedLib`, `Z.FastGBK`, `Z.DrawEngine`, `Z.Geometry2D/3D`, `Z.Status`, `Z.MemoryStream` and friends. Units in `src/` pull shared defines via `{$I ..\dep\Z.Define.inc}`.
- **Related projects**: Z raster and render libraries (`Z.MemoryRaster` / `Z.DrawEngine`), which consume the `.zFont` files; build tool [Z-PasMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake). The legacy Delphi FMX Font Builder is a prototype by the same author and is not part of this repository.

## Technology systems

Grouped by source files:

- Tool / application system (desktop CLI + MCP workbench)
- Rendering and graphics system (S09, `.zFont` glyph atlas and raster fonts)
- Base library system (S01, Z base units and `Z.FastGBK`)

## Code statistics

- Code lines (non-empty, non-comment): 218,925
- Physical lines: 286,210
- Code files: 310 (`.pas` / `.lpr` / `.inc`)
- Language: Pascal 218,925 lines (100%)
- Breakdown (code lines): `src/` + `cli/` + `mcp/` + `demos/lazarus/_351_ZFontBuilderLab/` 1,773 lines (10 files); `dep/` 217,152 lines (300 `.pas` / `.inc` files, plus 2 `.obj` and 1 `.RES`).
- Counting rule: code lines exclude `{ }`, `(* *)` and `//` comments and blank lines; binaries, form data (`.lfm`), project files (`.lpi` / `.pms`) and docs are not counted.

## Hypothetical AI Regeneration Cost Estimate

> Note: this repository is not necessarily generated entirely by AI; much of it may be hand-written. The numbers below only answer "what if the whole project were regenerated by AI from scratch" and do not represent actual spending. Same basis as the other Z-Series repositories: December 2026 API list prices (1 USD ≈ 7.1 CNY), daytime work (no idle-time discounts), three or more failed attempts on average (1 success + 3 retries = 4 attempts), each attempt counted as 5x source tokens input and 2x output, no cache or batch discounts.

- Source size: about 2,668,696 tokens (3.34 chars per token)
- Hypothetical token usage: about 53,373,920 input tokens, 21,349,568 output tokens
- DeepSeek (same Z-Series estimate basis): about CNY 1,056
- Claude (same basis): about CNY 2,273
- GPT (same basis): about CNY 2,273

## Demo screenshots

All captures are real windows of `ZFontBuilderLab.exe` taken with `PrintWindow` as-is (Windows 11 x64, 1920 × 1080 @ 100%), stored in `demos/screenshots/`, no retouching.

**Workbench `--demo`**: loads Tahoma 28 pt AA with the 95-glyph quick sample, builds `Tahoma_28(ASCII).zFont` (24,476 bytes, 95 glyphs), prints the build result in the log and renders the live preview with the selected font.

![](demos/screenshots/lab_demo.png)

**Workbench self-check**: after clicking the self-check button, the log appends `self-check passed: Tahoma (AA) glyphs=95 size=24 atlas=300x568` and the status label shows the pass state.

![](demos/screenshots/lab_selfcheck.png)

## About the author

**Lao Zhang (QQ: 600585)** · GitHub: [PassByYou888](https://github.com/PassByYou888)

Turned the FMX Font Builder that the Z-Series has always used into a self-contained pure Free Pascal + Lazarus LCL open-source project: core decoupled from UI, CLI / MCP / LCL workbench sharing one `.zFont` pipeline, with the dependency closure bundled so it compiles as cloned.

Issues, PRs and direct integration are welcome. Please build and verify against your own scenario before use.

**2026**, maintained.