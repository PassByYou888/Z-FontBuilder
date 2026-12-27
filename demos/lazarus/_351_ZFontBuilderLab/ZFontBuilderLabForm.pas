{ Z-FontBuilder workbench form - Lazarus LCL (Windows).

  Purpose: pick one or more installed system fonts, configure the same options
  as the original FMX Font Builder (size, AA, BOLD, Italic, charset) plus the
  crisp glyph beautifier and the curated CORE charset (Chinese + Chinese
  symbols + English + English symbols + BMP emoji), preview the font and build
  .zFont files for the Z raster engine.

  Click path: left list check fonts (or click to preview) -> adjust options ->
  "生成所选字体 (.zFont)" -> output directory shows built files in the log. }
unit ZFontBuilderLabForm;

{$mode delphi}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, CheckLst, ExtCtrls,
  Z.FontBuilder.Types, Z.FontBuilder.Charset, Z.FontBuilder.Core;

type
  TZFontBuilderLabForm = class(TForm)
    pnlHeader: TPanel;
    lblTitle: TLabel;
    lblSub: TLabel;
    pnlLeft: TPanel;
    lblSearch: TLabel;
    edtFilter: TEdit;
    lstFonts: TCheckListBox;
    lblFontCount: TLabel;
    lblTip: TLabel;
    pnlRight: TPanel;
    gbOptions: TGroupBox;
    lblSize: TLabel;
    edtSize: TEdit;
    chkAA: TCheckBox;
    chkBeautify: TCheckBox;
    chkBold: TCheckBox;
    chkItalic: TCheckBox;
    chkSample: TCheckBox;
    chkCore: TCheckBox;
    chkASCII: TCheckBox;
    chkGBK: TCheckBox;
    chkFULL: TCheckBox;
    lblOut: TLabel;
    edtOut: TEdit;
    btnBrowse: TButton;
    btnBuild: TButton;
    btnSelfCheck: TButton;
    lblStatus: TLabel;
    gbPreview: TGroupBox;
    paintPreview: TPaintBox;
    gbLog: TGroupBox;
    memLog: TMemo;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure FontClick(Sender: TObject);
    procedure PreviewPaint(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure BuildClick(Sender: TObject);
    procedure SelfCheckClick(Sender: TObject);
  private
    FAllFonts: TStringList;
    FAutoDone: Boolean;
    function CurrentFontName: string;
    procedure ApplyFilter(const f: string);
    procedure LogLine(const s: string);
    function OutDir: string;
    function BuildOptionFor(const name: string; sample: Boolean): TFontBuildOption;
    procedure RunSelfCheck;
  public
  end;

var
  ZFontBuilderLabForm: TZFontBuilderLabForm;

implementation

function HasParam(const key: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), key) then
      exit(True);
end;

function Lower(const s: string): string;
begin
  Result := LowerCase(s);
end;

procedure TZFontBuilderLabForm.FormCreate(Sender: TObject);
begin
  FAllFonts := TStringList.Create;
  FAutoDone := False;
  FAllFonts.AddStrings(Screen.Fonts);
  edtOut.Text := 'Fonts';
  edtFilter.Text := '';
  ApplyFilter('');
  LogLine(FBAppName + ' ' + FBAppVersion + ' 已就绪');
  LogLine('系统字体 ' + IntToStr(FAllFonts.Count) + ' 个；左侧勾选字体后点击「生成所选字体 (.zFont)」。');
end;

procedure TZFontBuilderLabForm.FormShow(Sender: TObject);
var
  i: Integer;
begin
  if FAutoDone then exit;
  FAutoDone := True;
  if HasParam('--auto') then
    begin
      RunSelfCheck;
      if Pos('通过', lblStatus.Caption) > 0 then
          Halt(0)
      else
          Halt(1);
    end
  else if HasParam('--demo') then
    begin
      { preselect Tahoma + quick sample so the window shows a real build }
      for i := 0 to lstFonts.Items.Count - 1 do
        if SameText(lstFonts.Items[i], 'Tahoma') then
          begin
            lstFonts.ItemIndex := i;
            lstFonts.Checked[i] := True;
            break;
          end;
      chkSample.Checked := True;
      edtSize.Text := '28';
      BuildClick(nil);
    end;
end;

procedure TZFontBuilderLabForm.LogLine(const s: string);
begin
  memLog.Lines.Add(s);
  { keep the newest line visible }
  memLog.SelStart := Length(memLog.Text);
  memLog.SelLength := 0;
end;

function TZFontBuilderLabForm.CurrentFontName: string;
begin
  if (lstFonts.ItemIndex >= 0) and (lstFonts.ItemIndex < lstFonts.Items.Count) then
      Result := lstFonts.Items[lstFonts.ItemIndex]
  else
      Result := '';
end;

function TZFontBuilderLabForm.OutDir: string;
var
  r: string;
begin
  r := Trim(edtOut.Text);
  if r = '' then r := 'Fonts';
  { a relative folder is resolved against the folder that holds the workbench exe }
  if (Length(r) >= 2) and (r[2] = ':') then
      Result := r
  else if (Length(r) >= 2) and (r[1] = '\') and (r[2] = '\') then
      Result := r
  else
      Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + r;
end;

procedure TZFontBuilderLabForm.ApplyFilter(const f: string);
var
  i: Integer;
  key: string;
  s: string;
begin
  key := Lower(Trim(f));
  lstFonts.Items.BeginUpdate;
  try
    lstFonts.Items.Clear;
    for i := 0 to FAllFonts.Count - 1 do
      begin
        s := FAllFonts[i];
        if (key = '') or (Pos(key, Lower(s)) > 0) then
            lstFonts.Items.Add(s);
      end;
  finally
    lstFonts.Items.EndUpdate;
  end;
  lblFontCount.Caption := Format('字体：%d / %d 个', [lstFonts.Items.Count, FAllFonts.Count]);
  if lstFonts.Items.Count > 0 then
      lstFonts.ItemIndex := 0;
  paintPreview.Invalidate;
end;

procedure TZFontBuilderLabForm.FilterChange(Sender: TObject);
begin
  ApplyFilter(edtFilter.Text);
end;

procedure TZFontBuilderLabForm.FontClick(Sender: TObject);
begin
  if CurrentFontName <> '' then
      lblStatus.Caption := '预览字体：' + CurrentFontName;
  paintPreview.Invalidate;
end;

procedure TZFontBuilderLabForm.PreviewPaint(Sender: TObject);
const
  SAMPLE = 'Z-FontBuilder 字体预览  AaBbCc 0123  你好，世界！';
var
  c: TCanvas;
  name: string;
  sz: Integer;
begin
  c := paintPreview.Canvas;
  c.Brush.Color := clWhite;
  c.Brush.Style := bsSolid;
  c.FillRect(paintPreview.ClientRect);
  c.Brush.Style := bsClear;
  name := CurrentFontName;
  if name = '' then name := 'Tahoma';
  sz := StrToIntDef(Trim(edtSize.Text), 36);
  if sz > 40 then sz := 40;
  if sz < 8 then sz := 8;
  c.Font.Name := name;
  c.Font.Size := sz;
  c.Font.Style := [];
  if chkBold.Checked then c.Font.Style := c.Font.Style + [fsBold];
  if chkItalic.Checked then c.Font.Style := c.Font.Style + [fsItalic];
  c.Font.Color := clBlack;
  { shrink the preview sample until it fits inside the paint box }
  while (sz > 8) and (c.TextWidth(SAMPLE) > paintPreview.ClientWidth - 24) do
    begin
      Dec(sz);
      c.Font.Size := sz;
    end;
  c.TextOut(12, 8, SAMPLE);
  c.Font.Size := 11;
  c.Font.Style := [];
  c.Font.Color := clGray;
  c.TextOut(12, 8 + sz + 18, Format('字体：%s   字号：%s pt   AA=%s  美化=%s  CORE=%s  BOLD=%s  Italic=%s', [name, Trim(edtSize.Text),
    BoolText(chkAA.Checked), BoolText(chkBeautify.Checked), BoolText(chkCore.Checked), BoolText(chkBold.Checked), BoolText(chkItalic.Checked)]));
end;

procedure TZFontBuilderLabForm.BrowseClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
begin
  dlg := TSelectDirectoryDialog.Create(Self);
  try
    dlg.Title := '选择 .zFont 输出目录';
    if DirectoryExists(edtOut.Text) then
        dlg.InitialDir := edtOut.Text;
    if dlg.Execute then
      begin
        edtOut.Text := dlg.FileName;
        LogLine('输出目录：' + edtOut.Text);
      end;
  finally
    dlg.Free;
  end;
end;

function TZFontBuilderLabForm.BuildOptionFor(const name: string; sample: Boolean): TFontBuildOption;
begin
  Result := MakeFontBuildOptionEx(name, StrToIntDef(Trim(edtSize.Text), FBDefaultSize),
    chkAA.Checked, chkBeautify.Checked, chkBold.Checked, chkItalic.Checked,
    chkASCII.Checked, chkCore.Checked, chkGBK.Checked, chkFULL.Checked);
  if sample then
    begin
      Result.CharsetASCII := True;
      Result.CharsetCore := False;
      Result.CharsetGBK := False;
      Result.CharsetFULL := False;
    end;
end;

procedure TZFontBuilderLabForm.BuildClick(Sender: TObject);
var
  names: TStringList;
  i: Integer;
  n: string;
  opt: TFontBuildOption;
  res: TFontBuildResult;
  ok: Boolean;
  sample: Boolean;
  okCount: Integer;
begin
  names := TStringList.Create;
  try
    for i := 0 to lstFonts.Items.Count - 1 do
      if lstFonts.Checked[i] then
          names.Add(lstFonts.Items[i]);
    if (names.Count = 0) and (CurrentFontName <> '') then
        names.Add(CurrentFontName);
    if names.Count = 0 then
      begin
        LogLine('请先在左侧勾选或点击一个字体。');
        exit;
      end;
    sample := chkSample.Checked;
    okCount := 0;
    for i := 0 to names.Count - 1 do
      begin
        n := names[i];
        opt := BuildOptionFor(n, sample);
        lblStatus.Caption := '正在构建 ' + n + ' …';
        Application.ProcessMessages;
        LogLine('构建：' + OptionToText(opt));
        if sample then
            ok := BuildFontFileFromChars(opt, GenerateVisibleAsciiChars, OutDir, True, res)
        else
            ok := BuildFontFile(opt, OutDir, False, res);
        if ok then
          begin
            Inc(okCount);
            LogLine(Format('  [OK] %s  glyphs=%d  bytes=%d  %s', [ExtractFileName(res.FileName), res.GlyphCount, res.ByteSize, res.Message]));
          end
        else
            LogLine('  [FAIL] ' + n + ' : ' + res.Message);
        lblStatus.Caption := '正在构建 ' + n + ' … 完成';
        Application.ProcessMessages;
      end;
    lblStatus.Caption := Format('完成 %d 个字体', [okCount]);
  finally
    names.Free;
  end;
end;

procedure TZFontBuilderLabForm.RunSelfCheck;
var
  outDir, info: string;
  opt: TFontBuildOption;
  res: TFontBuildResult;
  ok: Boolean;
  fs, gc, aw, ah: Integer;
  pass: Boolean;
begin
  outDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'SelfCheck';
  opt := MakeFontBuildOption('Tahoma', 24, True, False, False, True, False, False);
  ok := BuildFontFileFromChars(opt, GenerateVisibleAsciiChars, outDir, True, res);
  pass := False;
  if ok then
    begin
      pass := InspectZFontFile(res.FileName, info, fs, gc, aw, ah) and (fs = 24) and (gc >= 90);
      if pass then
          LogLine(Format('自检通过：%s glyphs=%d size=%d atlas=%dx%d', [info, gc, fs, aw, ah]))
      else
          LogLine('自检失败：读回的 .zFont 元数据不符');
      DeleteFile(res.FileName);
    end
  else
      LogLine('自检失败：' + res.Message);
  if pass then
    begin
      lblStatus.Caption := '自检通过';
      LogLine(FBAppName + ' ' + FBAppVersion + ' 自检通过');
    end
  else
    begin
      lblStatus.Caption := '自检失败';
      LogLine(FBAppName + ' ' + FBAppVersion + ' 自检失败');
    end;
end;

procedure TZFontBuilderLabForm.SelfCheckClick(Sender: TObject);
begin
  RunSelfCheck;
end;

{$R *.lfm}

end.
