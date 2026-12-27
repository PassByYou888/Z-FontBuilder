{ Z-FontBuilder - shared option record, validation and file naming }

unit Z.FontBuilder.Types;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\dep\Z.Define.inc}

interface

uses
  SysUtils;

const
  FBAppName = 'Z-FontBuilder';
  FBAppVersion = '1.0.0';
  FBFontExt = '.zFont';
  FBMinSize = 4;
  FBMaxSize = 512;
  FBDefaultSize = 36;

type
  { All switches of one font build, mirroring the original FMX Font Builder:
    size in points, optional antialias, bold, italic and the three charsets. }
  TFontBuildOption = record
    FontName: string;
    FontSize: Integer;
    Antialias: Boolean;
    Bold: Boolean;
    Italic: Boolean;
    CharsetASCII: Boolean;
    CharsetGBK: Boolean;
    CharsetFULL: Boolean;
  end;

  TFontBuildResult = record
    OK: Boolean;
    Skipped: Boolean;
    FileName: string;
    GlyphCount: Integer;
    ByteSize: Int64;
    Message: string;
  end;

function DefaultFontBuildOption: TFontBuildOption;
function MakeFontBuildOption(const fontName: string; size: Integer; aa, bold, italic, ascii_, gbk_, full_: Boolean): TFontBuildOption;
function OptionValid(const opt: TFontBuildOption): Boolean;
function OptionErrorText(const opt: TFontBuildOption): string;
function OptionCharsetCount(const opt: TFontBuildOption): Integer;
function MakeFontFileName(const opt: TFontBuildOption): string;
function OptionToText(const opt: TFontBuildOption): string;
function ParseBoolText(const s: string; def: Boolean): Boolean;
function BoolText(v: Boolean): string;

implementation

function DefaultFontBuildOption: TFontBuildOption;
begin
  Result.FontName := '';
  Result.FontSize := FBDefaultSize;
  Result.Antialias := True;
  Result.Bold := False;
  Result.Italic := False;
  Result.CharsetASCII := True;
  Result.CharsetGBK := True;
  Result.CharsetFULL := False;
end;

function MakeFontBuildOption(const fontName: string; size: Integer; aa, bold, italic, ascii_, gbk_, full_: Boolean): TFontBuildOption;
begin
  Result.FontName := fontName;
  Result.FontSize := size;
  Result.Antialias := aa;
  Result.Bold := bold;
  Result.Italic := italic;
  Result.CharsetASCII := ascii_;
  Result.CharsetGBK := gbk_;
  Result.CharsetFULL := full_;
end;

function OptionCharsetCount(const opt: TFontBuildOption): Integer;
begin
  Result := 0;
  if opt.CharsetASCII then Inc(Result);
  if opt.CharsetGBK then Inc(Result);
  if opt.CharsetFULL then Inc(Result);
end;

function OptionValid(const opt: TFontBuildOption): Boolean;
begin
  Result := (Trim(opt.FontName) <> '') and (opt.FontSize >= FBMinSize) and (opt.FontSize <= FBMaxSize) and (OptionCharsetCount(opt) > 0);
end;

function OptionErrorText(const opt: TFontBuildOption): string;
begin
  if Trim(opt.FontName) = '' then
      Result := 'font name is empty'
  else if (opt.FontSize < FBMinSize) or (opt.FontSize > FBMaxSize) then
      Result := Format('font size %d is out of range %d..%d', [opt.FontSize, FBMinSize, FBMaxSize])
  else if OptionCharsetCount(opt) = 0 then
      Result := 'at least one of ASCII / GBK / FULL charset must be enabled'
  else
      Result := '';
end;

function OptPart(const v: Boolean; const s: string): string;
begin
  if v then Result := s else Result := '';
end;

function MakeFontFileName(const opt: TFontBuildOption): string;
var
  s: string;
begin
  s := StringReplace(opt.FontName, ' ', '_', [rfReplaceAll]);
  Result := Format('%s_%s%d%s%s%s%s', [s, OptPart(opt.Bold, '(BOLD)'),
    opt.FontSize, OptPart(opt.Italic, '(Italic)'),
    OptPart(opt.CharsetASCII, '(ASCII)'), OptPart(opt.CharsetGBK, '(GBK)'),
    OptPart(opt.CharsetFULL, '(FULL)')]) + FBFontExt;
end;

function OptionToText(const opt: TFontBuildOption): string;
begin
  Result := Format('font="%s" size=%d AA=%s BOLD=%s ITALIC=%s ASCII=%s GBK=%s FULL=%s',
    [opt.FontName, opt.FontSize, BoolText(opt.Antialias), BoolText(opt.Bold), BoolText(opt.Italic),
    BoolText(opt.CharsetASCII), BoolText(opt.CharsetGBK), BoolText(opt.CharsetFULL)]);
end;

function ParseBoolText(const s: string; def: Boolean): Boolean;
var
  t: string;
begin
  t := LowerCase(Trim(s));
  if (t = '1') or (t = 'true') or (t = 'yes') or (t = 'on') then
      Result := True
  else if (t = '0') or (t = 'false') or (t = 'no') or (t = 'off') then
      Result := False
  else
      Result := def;
end;

function BoolText(v: Boolean): string;
begin
  if v then Result := 'true' else Result := 'false';
end;

end.
