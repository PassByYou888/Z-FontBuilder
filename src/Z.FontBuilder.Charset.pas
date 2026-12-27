{ Z-FontBuilder - charset enumeration and default preview text }
unit Z.FontBuilder.Charset;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\dep\Z.Define.inc}

interface

uses
  SysUtils, Classes, Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.UnicodeMixedLib, Z.FastGBK, Z.MemoryRaster, Z.FontBuilder.Types;

{ Enumerate BMP code points 0..$FFFF accepted by IfGBKChar for the enabled charsets.
  ASCII = 0..127, GBK = GBK double byte and single byte code pages, FULL = every
  code point the GBK table accepts (includes both). }
function GenerateCharList(ascii_, gbk_, full_: Boolean): TUArrayChar;
function GenerateCharListForOption(const opt: TFontBuildOption): TUArrayChar;

{ Printable ASCII only (0x20..0x7E): a small deterministic probe set used by
  self checks and quick sample builds. }
function GenerateVisibleAsciiChars: TUArrayChar;

{ Sample text used by the preview pane (same wording style as the original FMX
  Font Builder preview: latin rows, digits, full width forms, CJK, kana, hangul). }
function DefaultPreviewText: string;

implementation

function GenerateCharList(ascii_, gbk_, full_: Boolean): TUArrayChar;
var
  i, j: Integer;
  c: USystemChar;
begin
  SetLength(Result, 65536);
  j := 0;
  for i := 0 to $FFFF do
    begin
      c := USystemChar(i);
      if IfGBKChar(c, ascii_, gbk_, full_) then
        begin
          Result[j] := c;
          Inc(j);
        end;
    end;
  SetLength(Result, j);
end;

function GenerateCharListForOption(const opt: TFontBuildOption): TUArrayChar;
begin
  Result := GenerateCharList(opt.CharsetASCII, opt.CharsetGBK, opt.CharsetFULL);
end;

function GenerateVisibleAsciiChars: TUArrayChar;
var
  i, j: Integer;
begin
  SetLength(Result, 95);
  j := 0;
  for i := $20 to $7E do
    begin
      Result[j] := USystemChar(i);
      Inc(j);
    end;
end;

function DefaultPreviewText: string;
begin
  Result := 'abcdefghijklmnopqrstuvwxyz'#13#10 +
    'ABCDEFGHIJKLMNOPQRSTUVWXYZ'#13#10 +
    '0123456789 !@#$%^&*()_+-=[]{};:''",.<>/?\'#13#10 +
    '０１２３４５６７８９　！＠＃￥％……＆＊（）'#13#10 +
    '一二三四五六七八九十，。、《》？：“”'#13#10 +
    '您好，世界！Z-FontBuilder 字体构建器'#13#10 +
    'こんにちは、世界　안녕하세요　臺灣'#13#10 +
    'The quick brown fox jumps over the lazy dog.';
end;

end.
