# Z-FontBuilder MCP API

`zfontbuilder-mcp.exe` 是一个 stdio MCP 服务：从标准输入逐行读 JSON-RPC 2.0 消息，向标准输出逐行写响应（UTF-8 无 BOM，换行分隔，非 LSP 的 Content-Length 帧）。不需要任何网络端口。

- 协议版本：`2025-06-18`
- `serverInfo`：`name = "zfontbuilder-mcp"`，`version = "1.0.0"`（随 `Z.FontBuilder.Types.FBAppVersion`）
- 支持方法：`initialize`、`notifications/initialized`（通知，不回复）、`tools/list`、`tools/call`
- 工具结果统一为 `{"content":[{"type":"text","text":"<JSON 字符串>"}],"isError":false}`；出错时 `isError=true` 且 `text` 为错误说明。
- 行首若有 BOM 或其他杂字节，会被剥到第一个 `{` 或 `[` 再解析。

## 1. 初始化

```json
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"cli","version":"1"}}}
```

响应：

```json
{"jsonrpc":"2.0","id":1,"result":{"protocolVersion":"2025-06-18","capabilities":{"tools":{"listChanged":false}},"serverInfo":{"name":"zfontbuilder-mcp","version":"1.0.0"}}}
```

之后 send `{"jsonrpc":"2.0","method":"notifications/initialized"}` 再调用工具。

## 2. 工具清单

### 2.1 `fontbuilder_list_fonts`

列出系统字体家族（已排序去重，不含 `@` 竖排变体）。

- `filter`（string，可选）：不区分大小写子串过滤
- `limit`（integer，可选）：最多返回条数，默认 200

返回文本 JSON：`{"count":N,"fonts":["Tahoma", ...]}`

### 2.2 `fontbuilder_build_font`

从系统字体构建一个 `.zFont`。选项语义与原 FMX Font Builder 相同。

- `font`（string，**必填**）：字体家族名，例如 `Tahoma`
- `size`（integer，可选）：字号 pt，4..512，默认 36
- `out_dir`（string，可选）：输出目录，默认 `fonts`
- `aa`（boolean，可选）：抗锯齿，默认 `true`
- `bold` / `italic`（boolean，可选）：默认 `false`
- `ascii`（boolean，可选）：`Z.FastGBK` 可见字符集，默认 `false`
- `gbk`（boolean，可选）：GBK 字符集，默认 `true`
- `full`（boolean，可选）：所有大于 255 的 BMP 码点，默认 `false`
- `overwrite`（boolean，可选）：目标存在时是否重建，默认 `false`（存在则跳过）
- `sample`（boolean，可选）：只构建 95 个可打印 ASCII 探针字形（快），默认 `false`

返回文本 JSON：

```json
{"ok":true,"skipped":false,"file":"fonts/Tahoma_36(GBK).zFont","glyphs":65375,"bytes":12743025,"message":"built"}
```

`glyphs` 是请求并提交给字栅格表的字符数；去重后的开启字形数请用 `fontbuilder_inspect_zfont` 查看。

### 2.3 `fontbuilder_inspect_zfont`

读取已有 `.zFont` 的元数据。

- `path`（string，**必填**）

返回文本 JSON：

```json
{"ok":true,"file":"...","font_info":"Tahoma (AA)","font_size":24,"glyphs":95,"atlas_w":300,"atlas_h":568}
```

`glyphs` 这里读的是文件里的启用字形数（`TFontRaster.ActivtedWord`，MD5 去重后）。

### 2.4 `fontbuilder_selfcheck`

快速健康检查：在系统临时目录构建 Tahoma 24 pt AA 的 95 字形探针，读回校验字号与字形数。

返回文本 JSON：

```json
{"ok":true,"file":"...","glyphs":95,"bytes":20872,"font_size":24,"atlas_w":300,"atlas_h":568,"selfcheck":"true"}
```

## 3. 最小会话示例

```
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"demo","version":"1"}}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"fontbuilder_selfcheck","arguments":{}}}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"fontbuilder_build_font","arguments":{"font":"Tahoma","size":24,"out_dir":"out","sample":true,"overwrite":true}}}
```

## 4. 客户端配置示例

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

把 `command` 换成本机 `zfontbuilder-mcp.exe` 的路径即可。