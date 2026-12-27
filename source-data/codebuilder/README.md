# CodeBuilder source-data notes

`Z-FontBuilder.code_cfg` now records only the dependency-closure export recipe:

- `Rule_1` (`<shared-lib>\Chinese`): `Z.FastGBK.pas`
- `Rule_2` (`<shared-lib>\Render`): `Z.MemoryRaster.*`, `Z.Agg.*`, `Z.DrawEngine.pas`, `Z.JLS.*`
- `Rule_3` (root shared library): `Z.Core.*`, `Z.Json*`, `Z.PascalStrings.*`, `Z.Cipher*`, etc.

The six `Z.FontBuilder.*` business units in `src/` are **not** exported by CodeBuilder anymore. They depend on Windows GDI, so they are a platform-specific library and live directly in this open-source project repository rather than in a platform-independent shared library. Treat `src/Z.FontBuilder.*.pas` as the single source of truth on every clone (including the GitHub and Gitee remotes).

`../pascal-unit-rewriter/job.json` is kept as the historical record of the initial `FB.*` → `Z.FontBuilder.*` namespace rewrite during project creation.