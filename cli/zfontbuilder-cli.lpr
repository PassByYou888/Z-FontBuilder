{ Z-FontBuilder CLI - build Z raster engine .zFont files from installed system fonts.

  Legacy 8-argument form (batch compatibility):
    zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>

  Named flags:
    --font=<name> --size=<pt> --out=<dir> --aa= --beautify= --bold= --italic=
    --core= --ascii= --gbk= --full=
    --core defaults on: Chinese hanzi + Chinese symbols + printable ASCII +
    English symbols + BMP emoji symbols (kana/hangul/other scripts omitted).
    --beautify defaults on: crisp AA glyphs (exact 4x4 box downsample + S-curve).
    --overwrite            rebuild even if the target .zFont already exists
    --list-fonts[=filter]  list installed family names
    --inspect=<file>       print metadata of an existing .zFont
    --sample               build a 95 glyph printable-ASCII probe font (fast smoke test)
    --selfcheck            build + inspect a probe font and exit 0 on success
    --help / --version }
program zfontbuilder_cli;

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Classes, Z.FontBuilder.Types, Z.FontBuilder.Charset, Z.FontBuilder.Core;

function CmdArg(const Idx: Integer): string;
begin
  Result := ParamStr(Idx);
{$IFDEF MSWINDOWS}
  { FPC ParamStr returns the ANSI system code page (CP936 on Chinese
    Windows); the builder expects UTF-8 family names and paths. }
  Result := AnsiToUTF8(Result);
{$ENDIF}
end;

var
  gExit: Integer;
  gOpt: TFontBuildOption;
  gOutDir: string;
  gOverwrite: Boolean;
  gSample: Boolean;

procedure PrintHelp;
begin
  WriteLn(FBAppName, ' ', FBAppVersion, ' - Z raster engine font builder');
  WriteLn('usage: zfontbuilder-cli <fontName> <fontSize> <savePath> <AA> <BOLD> <ASCII> <GBK> <FULL>');
  WriteLn('       zfontbuilder-cli --font=Tahoma --size=28 --out=fonts [--aa=1 --beautify=1 --core=1 --overwrite]');
  WriteLn('       zfontbuilder-cli --font=Tahoma --size=28 --out=fonts --aa=0 --ascii=1 --core=0');
  WriteLn('       zfontbuilder-cli --list-fonts[=filter]');
  WriteLn('       zfontbuilder-cli --inspect=<file.zFont>');
  WriteLn('       zfontbuilder-cli --sample --font=Tahoma --size=28 --out=fonts');
  WriteLn('       zfontbuilder-cli --selfcheck');
  WriteLn('default charset: CORE = Chinese hanzi + Chinese symbols + printable ASCII + BMP emoji symbols');
  WriteLn('default AA glyphs: BEAUTIFY=1 (crisp, exact 4x4 box downsample + S-curve)');
end;

procedure DoListFonts(const filter: string);
var
  l: TStringList;
  i: Integer;
begin
  l := TStringList.Create;
  try
    ListSystemFonts(filter, l);
    for i := 0 to l.Count - 1 do
        WriteLn(l[i]);
    WriteLn('count=', l.Count);
  finally
    l.Free;
  end;
end;

procedure DoInspect(const fn: string);
var
  info: string;
  fs, gc, aw, ah: Integer;
begin
  if InspectZFontFile(fn, info, fs, gc, aw, ah) then
    begin
      WriteLn('file=', fn);
      WriteLn('font_info=', info);
      WriteLn('font_size=', fs);
      WriteLn('glyphs=', gc);
      WriteLn('atlas=', aw, 'x', ah);
    end
  else
    begin
      WriteLn('inspect failed: ', fn);
      gExit := 1;
    end;
end;

procedure DoBuild;
var
  res: TFontBuildResult;
  ok: Boolean;
  info: string;
  fs, gc, aw, ah: Integer;
  opt: TFontBuildOption;
begin
  if not OptionValid(gOpt) then
    begin
      WriteLn('invalid option: ', OptionErrorText(gOpt));
      gExit := 1;
      exit;
    end;
  opt := gOpt;
  if gSample then
    begin
      opt.CharsetASCII := True; opt.CharsetCore := False; opt.CharsetGBK := False; opt.CharsetFULL := False;
      ok := BuildFontFileFromChars(opt, GenerateVisibleAsciiChars, gOutDir, gOverwrite, res);
    end
  else
      ok := BuildFontFile(opt, gOutDir, gOverwrite, res);
  if ok then
    begin
      WriteLn('result=ok skipped=', res.Skipped, ' file=', res.FileName, ' glyphs=', res.GlyphCount, ' bytes=', res.ByteSize);
      if (not res.Skipped) and (not gSample) then
        begin
          if InspectZFontFile(res.FileName, info, fs, gc, aw, ah) then
              WriteLn('verify font_info=', info, ' size=', fs, ' glyphs=', gc, ' atlas=', aw, 'x', ah);
        end;
    end
  else
    begin
      WriteLn('result=FAIL message=', res.Message);
      gExit := 1;
    end;
end;

procedure DoSelfCheck;
var
  outDir, fn: string;
  ok: Boolean;
  res: TFontBuildResult;
  info: string;
  fs, gc, aw, ah: Integer;
  opt: TFontBuildOption;
begin
  outDir := IncludeTrailingPathDelimiter(GetTempDir) + 'zfontbuilder_selfcheck';
  opt := MakeFontBuildOption('Tahoma', 24, True, False, False, True, False, False);
  ok := BuildFontFileFromChars(opt, GenerateVisibleAsciiChars, outDir, True, res);
  if not ok then
    begin
      WriteLn('selfcheck FAIL build: ', res.Message);
      gExit := 1;
      exit;
    end;
  WriteLn('selfcheck build ok: ', res.FileName, ' glyphs=', res.GlyphCount, ' bytes=', res.ByteSize);
  fn := res.FileName;
  if InspectZFontFile(fn, info, fs, gc, aw, ah) then
    begin
      WriteLn('selfcheck inspect ok: info=', info, ' size=', fs, ' glyphs=', gc, ' atlas=', aw, 'x', ah);
      if (fs = 24) and (gc >= 90) then
        begin
          WriteLn('selfcheck PASS');
          DeleteFile(fn);
        end
      else
        begin
          WriteLn('selfcheck FAIL unexpected metadata');
          gExit := 1;
        end;
    end
  else
    begin
      WriteLn('selfcheck FAIL inspect');
      gExit := 1;
    end;
end;

var
  i, n: Integer;
  s, k, v, filter: string;
  legacy: array [1 .. 8] of string;
  hasLegacy: Boolean;
  wantListFonts, wantInspect: Boolean;
  inspectFile: string;
  coreSpecified, legacyCharsetSpecified: Boolean;
begin
  gExit := 0;
  gOpt := DefaultFontBuildOption;
  gOutDir := '.';
  gOverwrite := False;
  gSample := False;
  hasLegacy := False;
  wantListFonts := False;
  wantInspect := False;
  inspectFile := '';
  filter := '';
  n := 0;
  coreSpecified := False;
  legacyCharsetSpecified := False;

  for i := 1 to ParamCount do
    begin
      s := CmdArg(i);
      if (s = '--help') or (s = '-h') or (s = '/?') then
        begin
          PrintHelp;
          exit;
        end
      else if s = '--version' then
        begin
          WriteLn(FBAppName, ' ', FBAppVersion);
          exit;
        end
      else if s = '--selfcheck' then
        begin
          DoSelfCheck;
          exit;
        end
      else if s = '--overwrite' then
        gOverwrite := True
      else if s = '--sample' then
        gSample := True
      else if (s = '--list-fonts') or (Copy(s, 1, 13) = '--list-fonts=') then
        begin
          wantListFonts := True;
          if Pos('=', s) > 0 then filter := Copy(s, Pos('=', s) + 1, MaxInt);
        end
      else if Copy(s, 1, 10) = '--inspect=' then
        begin
          wantInspect := True;
          inspectFile := Copy(s, 11, MaxInt);
        end
      else if Copy(s, 1, 2) = '--' then
        begin
          if Pos('=', s) > 0 then
            begin
              k := LowerCase(Copy(s, 3, Pos('=', s) - 3));
              v := Copy(s, Pos('=', s) + 1, MaxInt);
              if k = 'font' then gOpt.FontName := v
              else if k = 'size' then gOpt.FontSize := StrToIntDef(v, gOpt.FontSize)
              else if k = 'out' then gOutDir := v
              else if k = 'aa' then gOpt.Antialias := ParseBoolText(v, True)
              else if k = 'beautify' then gOpt.Beautify := ParseBoolText(v, True)
              else if k = 'sharp' then gOpt.Beautify := ParseBoolText(v, True)
              else if k = 'bold' then gOpt.Bold := ParseBoolText(v, False)
              else if k = 'italic' then gOpt.Italic := ParseBoolText(v, False)
              else if k = 'core' then
                begin
                  gOpt.CharsetCore := ParseBoolText(v, True);
                  coreSpecified := True;
                end
              else if k = 'ascii' then
                begin
                  gOpt.CharsetASCII := ParseBoolText(v, False);
                  legacyCharsetSpecified := True;
                end
              else if k = 'gbk' then
                begin
                  gOpt.CharsetGBK := ParseBoolText(v, False);
                  legacyCharsetSpecified := True;
                end
              else if k = 'full' then
                begin
                  gOpt.CharsetFULL := ParseBoolText(v, False);
                  legacyCharsetSpecified := True;
                end;
            end;
        end
      else
        begin
          Inc(n);
          if n <= 8 then legacy[n] := s;
        end;
    end;

  if wantListFonts then
    begin
      DoListFonts(filter);
      exit;
    end;
  if wantInspect then
    begin
      DoInspect(inspectFile);
      exit;
    end;

  if n >= 8 then
    begin
      hasLegacy := True;
      gOpt.FontName := legacy[1];
      gOpt.FontSize := StrToIntDef(legacy[2], 0);
      gOutDir := legacy[3];
      gOpt.Antialias := ParseBoolText(legacy[4], True);
      gOpt.Beautify := True;
      gOpt.Bold := ParseBoolText(legacy[5], False);
      gOpt.Italic := False;
      gOpt.CharsetASCII := ParseBoolText(legacy[6], False);
      gOpt.CharsetCore := False;
      gOpt.CharsetGBK := ParseBoolText(legacy[7], False);
      gOpt.CharsetFULL := ParseBoolText(legacy[8], False);
    end
  else if (not coreSpecified) and legacyCharsetSpecified then
    begin
      { legacy --ascii/--gbk/--full flags given alone select legacy mode }
      gOpt.CharsetCore := False;
    end;

  if (Trim(gOpt.FontName) = '') then
    begin
      PrintHelp;
      gExit := 1;
    end
  else
      DoBuild;

  if gExit <> 0 then Halt(gExit);
end.
