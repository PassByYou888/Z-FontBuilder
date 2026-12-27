# Z-FontBuilder

> **A Z-Series open-source project**: a pure Free Pascal (FPC 3.2.2) builder that turns installed Windows system fonts into `.zFont` glyph atlases for the Z raster engine. It ships a console CLI (`zfontbuilder-cli`) and an MCP stdio server (`zfontbuilder-mcp`). The repository bundles the whole Z runtime closure (`dep/`) so it builds out of the box with Lazarus + FPC. The desktop workbench lives in the separate **Z-FontStudio** tool project.

- Showcase & docs: <https://zpascal.net/>
- Downloads: [zpascal.net](https://zpascal.net/) · [GitHub Releases](https://github.com/PassByYou888/Z-FontBuilder/releases) · [Gitee Releases](https://gitee.com/passbyyou888/Z-FontBuilder/releases)
- Repositories: [GitHub @PassByYou888/Z-FontBuilder](https://github.com/PassByYou888/Z-FontBuilder) · [Gitee @passbyyou888/Z-FontBuilder](https://gitee.com/passbyyou888/Z-FontBuilder)
- Desktop workbench: [Z-FontStudio](https://github.com/PassByYou888/Z-FontStudio) (separate open-source tool for humans, CLI and AI)
- Chinese version: [README.md](README.md) ｜ English: README_en.md

## What it does

- **Builds `.zFont` atlases for the Z raster engine**: pick an installed system font, set size, AA, sharp beautify, BOLD, Italic and charset, then generate a `.zFont` atlas that `TFontRaster` loads directly.
- **Crisp edges**: with AA + Beautify (the default), the 4x supersampled DIB is reduced with an exact 4x4 box filter and a smoothstep S-curve LUT (`FontInfo` gains ` (Sharp)`), removing the gray halo so glyphs stay crisp after linear sampling in the raster engine.
- **Curated CORE charset (default)**: Chinese hanzi U+4E00..U+9FFF, Chinese punctuation/full-width symbols, 95 printable ASCII characters, English punctuation and BMP emoji/symbol blocks; kana, hangul, Greek, Cyrillic and other scripts are omitted to shrink files and memory. Measured with Microsoft YaHei UI 28 pt: 6.46 MB vs 28.18 MB for legacy full GBK (about -77%).
- **Two entry points, one core**: `zfontbuilder-cli.exe` for batch/CLI work and `zfontbuilder-mcp.exe` for AI / MCP hosts; both share the six `Z.FontBuilder.*` units.
- **Self-contained**: `dep/` carries the 303-file Z runtime closure; no external packages or DLLs are required.
- **Pure FPC / Lazarus toolchain**: only `.lpr/.lpi` and `.pas/.inc` sources; no Delphi projects or UI code.

## Quick start

Unzip the release package on Windows 10 / 11 x64 and run:

```powershell
# 1) Health check: build a Tahoma 24 pt AA sharp 95-glyph probe and read it back
.\zfontbuilder-cli.exe --selfcheck

# 2) Default CORE charset + sharp beautify (example: Microsoft YaHei UI 28 pt)
.\zfontbuilder-cli.exe --font="Microsoft YaHei UI" --size=28 --out=fonts --aa=1 --beautify=1 --overwrite

# 3) Quick sample: 95 printable ASCII glyphs
.\zfontbuilder-cli.exe --sample --font=Tahoma --size=28 --out=fonts --overwrite

# 4) Legacy 8-argument form: font size out_dir AA BOLD ASCII GBK FULL
.\zfontbuilder-cli.exe Tahoma 28 fonts 1 0 1 0 0

# 5) List fonts / inspect an output
.\zfontbuilder-cli.exe --list-fonts=tahoma
.\zfontbuilder-cli.exe --inspect=fonts\Tahoma_28(ASCII).zFont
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

## CLI reference

- Legacy 8-argument form: `zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>`
- Named options: `--font= --size= --out= --aa= --beautify= --bold= --italic= --core= --ascii= --gbk= --full= [--overwrite]` (`--sharp=` is an alias of `--beautify=`)
- Helpers: `--sample` (95-glyph probe), `--list-fonts[=filter]`, `--inspect=<file.zFont>`, `--selfcheck`, `--version`, `--help`
- Booleans accept `1/0/true/false/yes/no/on/off`; `--size` ranges from 4 to 512. Named options default to `--core=1` when no charset flag is given; supplying a legacy `--ascii/--gbk/--full` flag without `--core` turns CORE off for legacy semantics.
- Output file stems are pure ASCII: letters, digits and `_ - .` stay, spaces/other ASCII become `_`, and non-ASCII code points are encoded as `U<hex4>` (e.g. `--font=微软雅黑` → `U5FAE_U8F6F_U96C5_U9ED1_40(CORE).zFont`); the original family name is preserved in `FontInfo`.

> **Charset notes**
> - **CORE (default)**: Chinese U+4E00..U+9FFF + Chinese punctuation/full-width symbols + printable ASCII 0x20..0x7E + English punctuation + BMP emoji/symbol blocks; other scripts are omitted. Microsoft YaHei UI 28 pt: 22,614 requested characters became 21,864 unique glyphs, 6,455,161 bytes in 73.9 s.
> - **ASCII**: 95 printable ASCII characters (0x20..0x7E); same as `--sample`.
> - **GBK / FULL (legacy)**: only effective when CORE is off; kept for old command lines.
> - **Emoji format boundary**: the `.zFont` character table uses 16-bit UTF-16 indices (0..0xFFFF), so only BMP emoji/symbols fit; supplementary-plane emoji (U+1F000+) cannot be indexed in the current format.

## MCP tools

`zfontbuilder-mcp.exe` speaks newline-delimited JSON-RPC 2.0 over stdio (protocol `2025-06-18`) and exposes four tools:

- `fontbuilder_list_fonts`: list installed system font families (`filter`, `limit`)
- `fontbuilder_build_font`: build a `.zFont` (`font`, `size`, `out_dir`, `aa`, `beautify`, `bold`, `italic`, `core`, `ascii`, `gbk`, `full`, `overwrite`, `sample`); defaults are `core=true`, `beautify=true`
- `fontbuilder_inspect_zfont`: read `.zFont` metadata (font info, size, glyph count, atlas dimensions)
- `fontbuilder_selfcheck`: fast 95-glyph probe self-check

See [docs/MCP_API.md](docs/MCP_API.md) for parameters and sample JSON.

## Build from source

Requires Lazarus (Free Pascal 3.2.2 x86_64-win64 with `lazbuild`) and [PascalMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake). From the repository root:

```powershell
pmmake pmmake.pms --build
# Or use the repository helper with explicit pmmake path
.\scripts\build.ps1 -Pmmake <path-to-pmmake.exe> -Rebuild
.\scripts\smoke_test.ps1
```

`pmmake.pms` generates `.lpi` files for `ZFontBuilderCli` and `ZFontBuilderMcp` and compiles them into `demos/lazarus/Binary/` (ignored by `.gitignore`). All paths are relative.

## Documentation

- [docs/DESIGN.md](docs/DESIGN.md): system design, four-step pipeline, charset semantics, glyph deduplication, performance
- [docs/MCP_API.md](docs/MCP_API.md): MCP protocol, tool parameters and sample session
- [docs/verification.md](docs/verification.md): build, CLI, MCP and engine verification records
- [PLATFORM_COMPATIBILITY.md](PLATFORM_COMPATIBILITY.md): platform matrix and performance baseline
- [CHANGELOG.md](CHANGELOG.md) · [llms.txt](llms.txt)
- [LICENSE_OVERVIEW.md](LICENSE_OVERVIEW.md) · [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) · [LICENSES/](LICENSES/)

## Repository layout

- `src/`: six business units — `Z.FontBuilder.Types` (options, validation, naming), `Z.FontBuilder.Charset` (CORE predicate, charset enumeration, 95-glyph probe, preview text), `Z.FontBuilder.GDI` (GDI glyph rasterization, sharp downsample + S-curve LUT, system font enumeration), `Z.FontBuilder.Core` (build/inspect/list facade), `Z.FontBuilder.JSON` (minimal JSON parser), `Z.FontBuilder.MCP` (stdio JSON-RPC server).
- `cli/zfontbuilder-cli.lpr`, `mcp/zfontbuilder-mcp.lpr`: two console projects.
- `dep/`: Z runtime closure, 303 files (195 `.pas`, 105 `.inc`, 2 `.obj`, 1 `.RES`).
- `pmmake.pms`: PascalMake project definitions.
- `scripts/`: `build.ps1` (pmmake wrapper), `smoke_test.ps1` (CLI + MCP smoke test).
- `source-data/`: CodeBuilder dependency-closure config, initial Pascal unit rewriter job (sanitized paths), artifact/screenshot manifest `manifest.json`; `src/` is the repository-owned home of the Windows-GDI-dependent units (see `source-data/codebuilder/README.md`).
- `demos/screenshots/`: engine render proof images (`sharp_compare.png`, `core_showcase.png`).
- Root files: `README.md`, `README_en.md`, `llms.txt`, `LICENSE`, `LICENSE_OVERVIEW.md`, `THIRD_PARTY_NOTICES.md`, `PLATFORM_COMPATIBILITY.md`, `CHANGELOG.md`, `LICENSES/`.

## Status and boundaries

- Target platform: Windows 10 / 11 x64; Windows 11 x64 is verified, Windows 10 is expected to work. Non-Windows platforms cannot build fonts (Windows GDI dependency).
- The graphical desktop UI is not in this repository: use the separate **Z-FontStudio** tool (Lazarus LCL, `Z-FontStudio.exe`).
- Generated `.zFont` files contain glyph bitmaps only; font licensing remains with the font owner — check the font license before redistributing outputs.
- Licensed under GPL-3.0-or-later; see [LICENSE](LICENSE) and [LICENSE_OVERVIEW.md](LICENSE_OVERVIEW.md).

## Verification renders

Real output rendered by `TFontRaster` from built `.zFont` files (not retouched):

`sharp_compare.png`: sharp beautify A/B (new AA + beautify / legacy AA / no AA at native, downscaled, enlarged and rotated sizes):

![Sharp beautify comparison](demos/screenshots/sharp_compare.png)

`core_showcase.png`: CORE charset showcase (Chinese, Chinese symbols, English, English symbols, BMP emoji):

![CORE charset showcase](demos/screenshots/core_showcase.png)

## About the author

老张 (PassByYou888), author of the Z-Series open-source projects. Issues and PRs are welcome; please compile and verify before adopting.

Copyright (C) 2026 老张 (PassByYou888). GPL-3.0-or-later.