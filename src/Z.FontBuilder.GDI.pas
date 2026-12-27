{ Z-FontBuilder - Windows GDI glyph renderer }

unit Z.FontBuilder.GDI;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\dep\Z.Define.inc}

interface

{$IFDEF MSWINDOWS}

uses
  Windows, SysUtils, Classes, Types, Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.UnicodeMixedLib, Z.MemoryRaster, Z.FontBuilder.Types;

type
  { Renders one character of a system font into a grayscale TMRaster cell.
    Cell layout follows the Z raster font atlas convention:
      cell width  = horizontal advance of the glyph at the requested point size,
      cell height = 2 * point size (the same 2x cell the original FMX builder
      produced), glyph baseline sits near the bottom of the cell.
    With Antialias on the glyph is rasterized at 4x and box filtered down
    (Antialias32 + Scale(1/4)), identical to the original builder pipeline. }
  TGDIGlyphRenderer = class(TCore_Object_Intermediate)
  private
    FOption: TFontBuildOption;
    FScale: Integer;
    FCellH: Integer;
    FMaxW: Integer;
    FDC: HDC;
    FDIB: HBITMAP;
    FOldBmp: HGDIOBJ;
    FBits: PByte;
    FFont: HFONT;
    FAscent: Integer;
    FDescent: Integer;
    FLineTop4: Integer;
  public
    constructor Create(const opt: TFontBuildOption);
    destructor Destroy; override;
    property CellHeight: Integer read FCellH;
    function MakeCharRaster(c: USystemChar): TMRaster;
  end;

{ Enumerate installed font families without the '@' vertical variants. }
procedure EnumerateSystemFonts(FontList: TStrings);

{$ENDIF MSWINDOWS}

implementation

{$IFDEF MSWINDOWS}

uses
  Math;

constructor TGDIGlyphRenderer.Create(const opt: TFontBuildOption);
var
  px, wantH, i: Integer;
  lf: TLogFontW;
  bmi: BITMAPINFO;
  tm: TTextMetricW;
  bits: Pointer;
  nameW: UnicodeString;
begin
  inherited Create;
  FOption := opt;
  if opt.Antialias then FScale := 4 else FScale := 1;
  FCellH := opt.FontSize * 2;
  px := Round(opt.FontSize * 96 / 72);
  if px < 4 then px := 4;
  wantH := px * FScale;
  FMaxW := FCellH * FScale;
  if FMaxW < wantH then FMaxW := wantH;

  FDC := CreateCompatibleDC(0);
  if FDC = 0 then
      raise Exception.Create('CreateCompatibleDC failed');

  FillChar(bmi, SizeOf(bmi), 0);
  bmi.bmiHeader.biSize := SizeOf(BITMAPINFOHEADER);
  bmi.bmiHeader.biWidth := FMaxW;
  bmi.bmiHeader.biHeight := -(FCellH * FScale); { top-down DIB }
  bmi.bmiHeader.biPlanes := 1;
  bmi.bmiHeader.biBitCount := 32;
  bmi.bmiHeader.biCompression := BI_RGB;
  FDIB := CreateDIBSection(FDC, bmi, DIB_RGB_COLORS, bits, 0, 0);
  if (FDIB = 0) or (bits = nil) then
      raise Exception.Create('CreateDIBSection failed');
  FBits := PByte(bits);
  FOldBmp := SelectObject(FDC, FDIB);

  FillChar(lf, SizeOf(lf), 0);
  lf.lfHeight := -wantH;
  lf.lfWidth := 0;
  lf.lfWeight := FW_NORMAL;
  if opt.Bold then lf.lfWeight := FW_BOLD;
  if opt.Italic then lf.lfItalic := 1;
  lf.lfCharSet := DEFAULT_CHARSET;
  lf.lfOutPrecision := OUT_TT_PRECIS;
  lf.lfClipPrecision := CLIP_DEFAULT_PRECIS;
  if opt.Antialias then
      lf.lfQuality := ANTIALIASED_QUALITY
  else
      lf.lfQuality := NONANTIALIASED_QUALITY;
  lf.lfPitchAndFamily := DEFAULT_PITCH or FF_DONTCARE;
  nameW := UTF8Decode(opt.FontName);
  for i := 0 to 30 do
    begin
      if i < Length(nameW) then
          lf.lfFaceName[i] := nameW[i + 1]
      else
          lf.lfFaceName[i] := #0;
    end;
  lf.lfFaceName[31] := #0;
  FFont := CreateFontIndirectW(lf);
  if FFont = 0 then
      raise Exception.CreateFmt('CreateFontIndirectW failed for "%s"', [opt.FontName]);
  SelectObject(FDC, FFont);

  FillChar(tm, SizeOf(tm), 0);
  GetTextMetricsW(FDC, @tm);
  FAscent := tm.tmAscent;
  FDescent := tm.tmDescent;
  FLineTop4 := FCellH * FScale - (FAscent + FDescent);
  if FLineTop4 < 0 then FLineTop4 := 0;

  SetBkMode(FDC, TRANSPARENT);
  SetTextColor(FDC, $00FFFFFF);
end;

destructor TGDIGlyphRenderer.Destroy;
begin
  if FFont <> 0 then DeleteObject(FFont);
  if FOldBmp <> 0 then SelectObject(FDC, FOldBmp);
  if FDIB <> 0 then DeleteObject(FDIB);
  if FDC <> 0 then DeleteDC(FDC);
  inherited Destroy;
end;

function TGDIGlyphRenderer.MakeCharRaster(c: USystemChar): TMRaster;
var
  wc: array [0 .. 1] of WideChar;
  sz: TSize;
  w4, h4, x, y, v: Integer;
  row: PByte;
  tmp, dst: TMRaster;
  r: TRect;
begin
  h4 := FCellH * FScale;
  wc[0] := WideChar(Ord(c));
  wc[1] := #0;
  sz.cx := 0; sz.cy := 0;
  GetTextExtentPoint32W(FDC, @wc[0], 1, sz);
  w4 := sz.cx;
  if w4 < 1 then w4 := 1;
  if w4 > FMaxW then w4 := FMaxW;

  { clear only the region this glyph touches to black }
  for y := 0 to h4 - 1 do
      FillChar(FBits[y * FMaxW * 4], w4 * 4, 0);
  TextOutW(FDC, 0, FLineTop4, @wc[0], 1);

  tmp := NewRaster();
  tmp.SetSize(w4, h4, RColorF(0, 0, 0));
  for y := 0 to h4 - 1 do
    begin
      row := FBits + y * FMaxW * 4;
      for x := 0 to w4 - 1 do
        begin
          v := row[x * 4];
          if v > 0 then
              tmp[x, y] := RColorF(v / 255, v / 255, v / 255);
        end;
    end;

  if FScale > 1 then
    begin
      Antialias32(tmp);
      tmp.Scale(1 / FScale);
    end;

  dst := NewRaster();
  if tmp.Width > FCellH then
      r := Rect(0, 0, FCellH, Min(tmp.Height, FCellH))
  else
      r := Rect(0, 0, tmp.Width, Min(tmp.Height, FCellH));
  dst.SetSize(r.Width, r.Height, RColorF(0, 0, 0));
  if (r.Width > 0) and (r.Height > 0) then
      tmp.DrawTo(dst, 0, 0, r);
  disposeObject(tmp);
  Result := dst;
end;

function EnumFontsProcW(var LogFont: TEnumLogFontExW; var TextMetric: TNewTextMetricExW; FontType: DWORD; Data: LPARAM): Integer; stdcall;
var
  buf: array [0 .. 32] of WideChar;
  i: Integer;
  s: string;
begin
  Result := 1;
  { lfFaceName is a fixed 32 wide-char field and may not be zero terminated }
  for i := 0 to 31 do
    begin
      buf[i] := LogFont.elfLogFont.lfFaceName[i];
      if buf[i] = #0 then break;
    end;
  buf[32] := #0;
  s := UTF8Encode(WideCharToString(@buf[0]));
  if (s <> '') and (s[1] <> '@') then
      TStringList(Data).Add(s);
end;

procedure EnumerateSystemFonts(FontList: TStrings);
var
  DC: HDC;
  lf: TLogFontW;
  tmp: TStringList;
  i: Integer;
begin
  tmp := TStringList.Create;
  try
    tmp.Sorted := True;
    tmp.Duplicates := dupIgnore;
    DC := GetDC(0);
    try
      FillChar(lf, SizeOf(lf), 0);
      lf.lfCharSet := DEFAULT_CHARSET;
      EnumFontFamiliesExW(DC, lf, @EnumFontsProcW, LPARAM(tmp), 0);
    finally
      ReleaseDC(0, DC);
    end;
    FontList.Assign(tmp);
  finally
    tmp.Free;
  end;
end;

{$ENDIF MSWINDOWS}

end.
