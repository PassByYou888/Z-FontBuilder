# Z-FontBuilder

> **A Z-Series open-source project**: a pure Free Pascal (FPC 3.2.2) + Lazarus LCL tool that turns installed Windows system fonts into `.zFont` glyph atlases for the Z raster engine. It ships a console CLI (`zfontbuilder-cli`), an MCP stdio server (`zfontbuilder-mcp`) and a Lazarus LCL workbench (`ZFontBuilderLab`). It is an independent Free Pascal + Lazarus LCL rewrite of the legacy Delphi FMX Font Builder and does not depend on Delphi, FMX or VCL; the repository bundles the whole Z runtime closure (`dep/`) so it builds out of the box with Lazarus + FPC.

- Showcase & docs: <https://zpascal.net/>
- Downloads: [zpascal.net](https://zpascal.net/) · [GitHub Releases](https://github.com/PassByYou888/Z-FontBuilder/releases) · [Gitee Releases](https://gitee.com/passbyyou888/Z-FontBuilder/releases)
- Source: [GitHub @PassByYou888/Z-FontBuilder](https://github.com/PassByYou888/Z-FontBuilder) · [Gitee @passbyyou888/Z-FontBuilder](https://gitee.com/passbyyou888/Z-FontBuilder)
- Community: [Z-Series invitation](https://zpascal.net/join.html) · [forum thread](https://zpascal.net/forum/t/12)
- English: README_en.md | 中文版：[README.md](README.md)

## What it does for you

- **Fonts for the Z raster engine**: pick an installed system font, choose point size, antialias (AA), **beautify (sharp edges)**, BOLD, Italic and charset, and get a `.zFont` glyph atlas that `TFontRaster` can load directly.
- **Crisp edges (v1.1)**: with AA on, the default "beautify" path skips the old blur-prone chain and reads the 4x supersampled GDI DIB directly: exact 4x4 box downsampling followed by a smoothstep S-curve LUT (`FontInfo` appends ` (Sharp)`). Edges stay crisp after the Z engine's linear sampling instead of looking hazy.
- **Curated CORE charset (v1.1 default)**: by default only **Chinese (U+4E00..U+9FFF) + Chinese punctuation/full-width symbols + 95 printable ASCII + English punctuation + BMP emoji/symbol blocks** are generated; kana, hangul, Greek, Cyrillic and other scripts are omitted. The atlas shrinks dramatically (Microsoft YaHei UI 28 pt: 6.46 MB vs 28.18 MB for the legacy GBK build, about -77%).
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

# 3) Quick sample (95 printable ASCII glyphs only, for smoke tests)
.\zfontbuilder-cli.exe --sample --font=Tahoma --size=28 --out=fonts --overwrite

# 3b) Default CORE charset + sharp beautify build of a Chinese system font
.\zfontbuilder-cli.exe --font="Microsoft YaHei UI" --size=28 --out=fonts --aa=1 --beautify=1 --overwrite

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
- Named flags: `--font= --size= --out= --aa= --beautify= --bold= --italic= --core= --ascii= --gbk= --full= [--overwrite]` (`--sharp=` is an alias of `--beautify=`)
- Helpers: `--sample` (95-glyph probe), `--list-fonts[=filter]`, `--inspect=<file.zFont>`, `--selfcheck`, `--version`, `--help`
- Booleans accept `1/0/true/false/yes/no/on/off`; `--size` range is 4..512. Named flags default to `--core=1` when no charset switch is given; explicitly passing legacy flags (`--ascii/--gbk/--full`) without `--core` turns CORE off for legacy compatibility.
- Workbench switches: `--demo` (auto sample), `--auto` (headless self-check, exit code 0/1), `--version`.

> **Charset note (v1.1)**:
> - **CORE (default)**: Chinese U+4E00..U+9FFF (~21k hanzi) + CJK/full-width punctuation + printable ASCII 0x20..0x7E + English punctuation + BMP emoji/symbol blocks (arrows, misc technical, geometric shapes, misc symbols, dingbats, supplemental arrows, plus © ® ™ ☺ ✓ ✈ etc.). Kana, hangul, Greek, Cyrillic and other scripts are deliberately omitted. Measured with Microsoft YaHei UI 28 pt: 22,614 requested chars → 21,864 deduplicated glyphs, 6,455,161 bytes, 73.9 s.
> - **ASCII**: fixed at 95 printable ASCII characters (0x20..0x7E); `--sample` and the workbench "quick sample" use the same probe set.
> - **GBK / FULL (legacy)**: kept for old command lines, only active when CORE is off; CORE is the new default and recommended path.
> - **Emoji format limit**: the `.zFont` glyph table is indexed by 16-bit UTF-16 code units (0..0xFFFF), so only BMP symbol emoji fit; supplementary-plane emoji (U+1F000+, e.g. 😀 🚀) cannot be indexed by the current format and are omitted.
> - Beautify only changes raster sampling / alpha shaping, not the charset; `--beautify=0` falls back to the legacy AA pipeline for A/B comparison.

## MCP tools

`zfontbuilder-mcp.exe` speaks stdio JSON-RPC 2.0, protocol version `2025-06-18`, with four tools:

- `fontbuilder_list_fonts`: list system font families (optional `filter` / `limit`)
- `fontbuilder_build_font`: build a `.zFont` (`font`, `size`, `out_dir`, `aa`, `beautify`, `bold`, `italic`, `core`, `ascii`, `gbk`, `full`, `overwrite`, `sample`); defaults `core=true`, `beautify=true`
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

- `src/`: six business units — `Z.FontBuilder.Types` (options, validation, naming, including `Beautify` / `CharsetCore`), `Z.FontBuilder.Charset` (CORE predicate, charset enumeration, 95-char probe, preview text), `Z.FontBuilder.GDI` (GDI glyph rasterizer with sharp 4x4 box downsample and S-curve LUT, system font enumeration), `Z.FontBuilder.Core` (build / inspect / list facade), `Z.FontBuilder.JSON` (minimal JSON parser), `Z.FontBuilder.MCP` (stdio JSON-RPC server).
- `cli/zfontbuilder-cli.lpr`, `mcp/zfontbuilder-mcp.lpr`: the two console programs.
- `demos/lazarus/_351_ZFontBuilderLab/`: LCL workbench with paired `ZFontBuilderLabForm.lfm` / `.pas` and the `.lpr` project; `demos/screenshots/` holds real run captures.
- `dep/`: Z runtime closure, 303 files (195 `.pas`, 105 `.inc`, 2 `.obj`, 1 `.RES`).
- `pmmake.pms`: PascalMake project definition.
- `scripts/`: `build.ps1` (pmmake wrapper), `smoke_test.ps1` (CLI + MCP smoke test).
- `source-data/`: dependency-closure CodeBuilder config, initial Pascal unit rewriter job (paths sanitised), artifact and screenshot manifest `manifest.json`; the `src/` business units are owned directly by this repository (platform-specific code is not stored in an external shared library), see `source-data/codebuilder/README.md`.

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

- Code lines (non-empty, non-comment): 219,117
- Physical lines: 286,470
- Code files: 310 (`.pas` / `.lpr` / `.inc`)
- Language: Pascal 219,117 lines (100%)
- Breakdown (code lines): `src/` + `cli/` + `mcp/` + `demos/lazarus/_351_ZFontBuilderLab/` 1,965 lines (10 files); `dep/` 217,152 lines (300 `.pas` / `.inc` files, plus 2 `.obj` and 1 `.RES`).
- Counting rule: code lines exclude `{ }`, `(* *)` and `//` comments and blank lines; binaries, form data (`.lfm`), project files (`.lpi` / `.pms`) and docs are not counted.

## Hypothetical AI Regeneration Cost Estimate

> Note: this repository is not necessarily generated entirely by AI; much of it may be hand-written. The numbers below only answer "what if the whole project were regenerated by AI from scratch" and do not represent actual spending. Same basis as the other Z-Series repositories: December 2026 API list prices (1 USD ≈ 7.1 CNY), daytime work (no idle-time discounts), three or more failed attempts on average (1 success + 3 retries = 4 attempts), each attempt counted as 5x source tokens input and 2x output, no cache or batch discounts.

- Source size: about 2,672,037 tokens (3.34 chars per token)
- Hypothetical token usage: about 53,440,740 input tokens, 21,376,296 output tokens
- DeepSeek (same Z-Series estimate basis): about CNY 1,058
- Claude (same basis): about CNY 2,276
- GPT (same basis): about CNY 2,276

## Demo screenshots

All captures are real windows of `ZFontBuilderLab.exe` taken with `PrintWindow` as-is (Windows 11 x64, 1920 × 1080 @ 100%), stored in `demos/screenshots/`, no retouching.

**Workbench `--demo`**: loads Tahoma 28 pt AA with beauty (sharp) enabled and the 95-glyph quick sample, builds `Tahoma_28(ASCII).zFont` (12,422 bytes, 95 glyphs), prints the build result in the log and renders the live preview with the selected font.

![](demos/screenshots/lab_demo.png)

**Workbench self-check**: after clicking the self-check button, the log appends `自检通过: Tahoma (AA) (Sharp) glyphs=95 size=24 atlas=300x568` and the status label shows the pass state.

![](demos/screenshots/lab_selfcheck.png)

**Sharp beautify A/B**: `TFontRaster` renders three Tahoma 28 pt fonts — gold is the new default `AA + Beautify`, pink is legacy AA, green is no AA — shown at native 28 px, linear-scaled 18 px / 13 px, 2x magnification and rotated -9°.

![](demos/screenshots/sharp_compare.png)

**CORE charset showcase**: Microsoft YaHei UI 28 pt `CORE` (Chinese + Chinese punctuation + English/punctuation + full-width + BMP emoji/symbol blocks, AA + sharp) rendered through `TFontRaster`; the omitted kana / hangul / Greek / Cyrillic lines stay blank, proving they are not in the atlas.

![](demos/screenshots/core_showcase.png)

## About the author

**Lao Zhang (QQ: 600585)** · GitHub: [PassByYou888](https://github.com/PassByYou888)

Turned the FMX Font Builder that the Z-Series has always used into a self-contained pure Free Pascal + Lazarus LCL open-source project: core decoupled from UI, CLI / MCP / LCL workbench sharing one `.zFont` pipeline, with the dependency closure bundled so it compiles as cloned.

Issues, PRs and direct integration are welcome. Please build and verify against your own scenario before use.

**2026**, maintained.