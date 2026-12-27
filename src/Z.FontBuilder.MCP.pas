{ Z-FontBuilder MCP server - stdio JSON-RPC 2.0 (newline delimited) exposing the
  font building pipeline to MCP hosts such as Z-AgentHub / Claude / IDE clients.

  Tools:
    fontbuilder_list_fonts     filter?, limit?
    fontbuilder_build_font     font, size?, out_dir?, aa?, beautify?, bold?, italic?, core?, ascii?, gbk?, full?, overwrite?, sample?
    fontbuilder_inspect_zfont  path
    fontbuilder_selfcheck      - }

unit Z.FontBuilder.MCP;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\dep\Z.Define.inc}

interface

uses
  SysUtils, Classes, Z.FontBuilder.Types, Z.FontBuilder.Charset, Z.FontBuilder.Core, Z.FontBuilder.JSON;

procedure RunMCPServer;

implementation

const
  MCPProtocolVersion = '2025-06-18';
  MCPServerName = 'zfontbuilder-mcp';

function ToolListJSON: string;
begin
  Result := '[' +
    '{"name":"fontbuilder_list_fonts","description":"List installed Windows system font families (sorted, unique, without @ vertical variants).","inputSchema":{"type":"object","properties":{"filter":{"type":"string","description":"case-insensitive substring filter"},"limit":{"type":"integer","description":"max names returned, default 200"}}}},' +
    '{"name":"fontbuilder_build_font","description":"Build a Z raster engine .zFont glyph atlas from an installed system font. Default charset is CORE: Chinese hanzi + Chinese symbols + printable ASCII + BMP emoji symbols (other scripts omitted). AA glyphs are beautified (crisp edges) by default. Legacy ASCII/GBK/FULL flags remain available.","inputSchema":{"type":"object","properties":{"font":{"type":"string","description":"font family name, e.g. Tahoma"},"size":{"type":"integer","description":"point size 4..512, default 36"},"out_dir":{"type":"string","description":"output directory, default fonts"},"aa":{"type":"boolean","description":"antialias (4x supersample), default true"},"beautify":{"type":"boolean","description":"crisp glyph beautification (exact 4x4 box downsample + S-curve), default true"},"bold":{"type":"boolean"},"italic":{"type":"boolean"},"core":{"type":"boolean","description":"curated Chinese + Chinese symbols + English + English symbols + BMP emoji charset, default true"},"ascii":{"type":"boolean","description":"printable ASCII only; supplying a legacy flag without core disables CORE"},"gbk":{"type":"boolean","description":"legacy broad GBK flag"},"full":{"type":"boolean","description":"legacy all BMP code points above 255"},"overwrite":{"type":"boolean","description":"rebuild when target exists"},"sample":{"type":"boolean","description":"only 95 printable ASCII probe glyphs (fast)"}},"required":["font"]}},' +
    '{"name":"fontbuilder_inspect_zfont","description":"Read metadata (font info, size, glyph count, atlas size) of an existing .zFont file.","inputSchema":{"type":"object","properties":{"path":{"type":"string"}},"required":["path"]}},' +
    '{"name":"fontbuilder_selfcheck","description":"Build a 95 glyph probe font, read it back and verify metadata. Fast health check.","inputSchema":{"type":"object","properties":{}}}' +
    ']';
end;

function TextContent(const text: string; isError: Boolean): string;
begin
  Result := '{"content":[{"type":"text","text":' + JsonQuote(text) + '}],"isError":' + LowerCase(BoolText(isError)) + '}';
end;

function PropOrNil(v: TJValue; const key: string): TJValue;
begin
  if v = nil then Result := nil else Result := v.Prop(key);
end;

function ArgStr(v: TJValue; const key, def: string): string;
begin
  if v = nil then Result := def else Result := v.GetStr(key, def);
end;

function ArgInt(v: TJValue; const key: string; def: Integer): Integer;
begin
  if v = nil then Result := def else Result := v.GetInt(key, def);
end;

function ArgBool(v: TJValue; const key: string; def: Boolean): Boolean;
begin
  if v = nil then Result := def else Result := v.GetBool(key, def);
end;

function DoListFonts(const args: TJValue): string;
var
  l: TStringList;
  filter: string;
  limit, i: Integer;
  text_: string;
begin
  filter := ArgStr(args, 'filter', '');
  limit := ArgInt(args, 'limit', 200);
  if limit <= 0 then limit := 200;
  l := TStringList.Create;
  try
    ListSystemFonts(filter, l);
    text_ := '{"count":' + IntToStr(l.Count) + ',"fonts":[';
    for i := 0 to l.Count - 1 do
      begin
        if i >= limit then break;
        if i > 0 then text_ := text_ + ',';
        text_ := text_ + JsonQuote(l[i]);
      end;
    text_ := text_ + ']}';
    Result := TextContent(text_, False);
  finally
    l.Free;
  end;
end;

function DoBuildFont(const args: TJValue): string;
var
  opt: TFontBuildOption;
  outDir: string;
  overwrite_, sample: Boolean;
  res: TFontBuildResult;
  ok: Boolean;
  legacySpecified: Boolean;
  text_: string;
begin
  opt := DefaultFontBuildOption;
  opt.FontName := ArgStr(args, 'font', '');
  opt.FontSize := ArgInt(args, 'size', FBDefaultSize);
  opt.Antialias := ArgBool(args, 'aa', True);
  opt.Beautify := ArgBool(args, 'beautify', True);
  opt.Bold := ArgBool(args, 'bold', False);
  opt.Italic := ArgBool(args, 'italic', False);
  legacySpecified := (args <> nil) and
    ((args.Prop('ascii') <> nil) or (args.Prop('gbk') <> nil) or (args.Prop('full') <> nil));
  if (args = nil) or (args.Prop('core') = nil) then
    begin
      { a legacy charset flag without an explicit core flag selects legacy mode }
      opt.CharsetCore := not legacySpecified;
    end
  else
      opt.CharsetCore := ArgBool(args, 'core', True);
  opt.CharsetASCII := ArgBool(args, 'ascii', False);
  opt.CharsetGBK := ArgBool(args, 'gbk', False);
  opt.CharsetFULL := ArgBool(args, 'full', False);
  outDir := ArgStr(args, 'out_dir', 'fonts');
  overwrite_ := ArgBool(args, 'overwrite', False);
  sample := ArgBool(args, 'sample', False);
  if sample then
    begin
      opt.CharsetASCII := True; opt.CharsetCore := False; opt.CharsetGBK := False; opt.CharsetFULL := False;
      ok := BuildFontFileFromChars(opt, GenerateVisibleAsciiChars, outDir, overwrite_, res);
    end
  else
      ok := BuildFontFile(opt, outDir, overwrite_, res);
  text_ := Format('{"ok":%s,"skipped":%s,"file":%s,"glyphs":%d,"bytes":%d,"beautify":%s,"charset_core":%s,"message":%s}',
    [BoolText(ok), BoolText(res.Skipped), JsonQuote(res.FileName), res.GlyphCount, res.ByteSize,
     BoolText(opt.Beautify), BoolText(opt.CharsetCore), JsonQuote(res.Message)]);
  Result := TextContent(text_, not ok);
end;

function DoInspect(const args: TJValue): string;
var
  fn, info: string;
  fs, gc, aw, ah: Integer;
  ok: Boolean;
begin
  fn := ArgStr(args, 'path', '');
  ok := InspectZFontFile(fn, info, fs, gc, aw, ah);
  if ok then
      Result := TextContent(Format('{"ok":true,"file":%s,"font_info":%s,"font_size":%d,"glyphs":%d,"atlas_w":%d,"atlas_h":%d}',
      [JsonQuote(fn), JsonQuote(info), fs, gc, aw, ah]), False)
  else
      Result := TextContent(Format('{"ok":false,"file":%s,"message":"cannot load zFont"}', [JsonQuote(fn)]), True);
end;

function DoSelfCheck: string;
var
  outDir, info: string;
  opt: TFontBuildOption;
  res: TFontBuildResult;
  ok: Boolean;
  fs, gc, aw, ah: Integer;
  pass: Boolean;
  text_: string;
begin
  outDir := IncludeTrailingPathDelimiter(GetTempDir) + 'zfontbuilder_mcp_selfcheck';
  opt := MakeFontBuildOption('Tahoma', 24, True, False, False, True, False, False);
  ok := BuildFontFileFromChars(opt, GenerateVisibleAsciiChars, outDir, True, res);
  pass := False;
  if ok then
    begin
      pass := InspectZFontFile(res.FileName, info, fs, gc, aw, ah) and (fs = 24) and (gc >= 90);
      if pass then DeleteFile(res.FileName);
      text_ := Format('{"ok":%s,"file":%s,"glyphs":%d,"bytes":%d,"font_size":%d,"atlas_w":%d,"atlas_h":%d,"selfcheck":"%s"}',
        [BoolText(ok), JsonQuote(res.FileName), res.GlyphCount, res.ByteSize, fs, aw, ah, LowerCase(BoolText(pass))]);
    end
  else
      text_ := Format('{"ok":false,"message":%s,"selfcheck":"fail"}', [JsonQuote(res.Message)]);
  Result := TextContent(text_, not pass);
end;

function HandleToolsCall(params: TJValue): string;
var
  name: string;
  args: TJValue;
  resultText: string;
begin
  name := ArgStr(params, 'name', '');
  args := PropOrNil(params, 'arguments');
  if name = 'fontbuilder_list_fonts' then
      resultText := DoListFonts(args)
  else if name = 'fontbuilder_build_font' then
      resultText := DoBuildFont(args)
  else if name = 'fontbuilder_inspect_zfont' then
      resultText := DoInspect(args)
  else if name = 'fontbuilder_selfcheck' then
      resultText := DoSelfCheck
  else
      resultText := TextContent('unknown tool: ' + name, True);
  Result := '{"jsonrpc":"2.0","id":%s,"result":%s}';
  Result := Format(Result, ['%ID%', resultText]);
end;

function HandleRequest(const line: string): string;
var
  root, idv, params: TJValue;
  err, method, rid, idText: string;
  hasId: Boolean;
begin
  Result := '';
  if not ParseJSON(line, root, err) then
    begin
      Result := '{"jsonrpc":"2.0","id":null,"error":{"code":-32700,"message":"parse error: ' + JsonEscape(err) + '"}}';
      exit;
    end;
  try
    method := root.GetStr('method', '');
    idv := root.Prop('id');
    hasId := (idv <> nil) and (idv.Kind <> jkNull);
    idText := JsonIDText(idv);
    if (method = '') or (not hasId) then
      begin
        Result := ''; { notification: no response }
        exit;
      end;
    params := root.Prop('params');
    if method = 'initialize' then
      Result := '{"jsonrpc":"2.0","id":' + idText + ',"result":{"protocolVersion":"' + MCPProtocolVersion +
        '","capabilities":{"tools":{"listChanged":false}},"serverInfo":{"name":"' + MCPServerName + '","version":"' + FBAppVersion + '"}}}'
    else if method = 'ping' then
      Result := '{"jsonrpc":"2.0","id":' + idText + ',"result":{}}'
    else if method = 'tools/list' then
      Result := '{"jsonrpc":"2.0","id":' + idText + ',"result":{"tools":' + ToolListJSON + '}}'
    else if method = 'tools/call' then
      begin
        rid := HandleToolsCall(params);
        rid := StringReplace(rid, '%ID%', idText, []);
        Result := rid;
      end
    else
        Result := '{"jsonrpc":"2.0","id":' + idText + ',"error":{"code":-32601,"message":"method not found: ' + JsonEscape(method) + '"}}';
  finally
    root.Free;
  end;
end;

procedure WriteStdoutRaw(const S: string);
var
  off, n: LongInt;
begin
  off := 1;
  while off <= Length(S) do
    begin
      n := FileWrite(StdOutputHandle, S[off], Length(S) - off + 1);
      if n <= 0 then Break;
      Inc(off, n);
    end;
end;

procedure RunMCPServer;
var
  buf: array[0..4095] of Byte;
  pending, chunk, line: string;
  start, i, n: LongInt;

  procedure EmitLine(const RawLine: string);
  var
    s, resp: string;
  begin
    s := RawLine;
    if (s <> '') and (s[Length(s)] = #13) then
      SetLength(s, Length(s) - 1);
    { tolerate UTF-8 BOM or stray control bytes some hosts prepend to the first line }
    while (s <> '') and (s[1] <> '{') and (s[1] <> '[') do
      Delete(s, 1, 1);
    s := TrimRight(s);
    if s = '' then Exit;
    resp := HandleRequest(s);
    if resp <> '' then
      WriteStdoutRaw(resp + #10);
  end;

begin
  { Read/write raw bytes: FPC TextFile I/O converts through the ANSI/OEM code
    page on Windows, which corrupts UTF-8 Chinese font names in JSON input. }
  SetMultiByteConversionCodePage(CP_UTF8);
  pending := '';
  repeat
    n := FileRead(StdInputHandle, buf, SizeOf(buf));
    if n <= 0 then Break;
    SetLength(chunk, n);
    Move(buf[0], chunk[1], n);
    pending := pending + chunk;
    start := 1;
    for i := 1 to Length(pending) do
      if pending[i] = #10 then
        begin
          line := Copy(pending, start, i - start);
          EmitLine(line);
          start := i + 1;
        end;
    if start > 1 then
      Delete(pending, 1, start - 1);
  until False;
  if pending <> '' then
    EmitLine(pending);
end;

end.
