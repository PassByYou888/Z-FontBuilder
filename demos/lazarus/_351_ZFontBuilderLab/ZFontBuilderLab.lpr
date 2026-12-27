{ Z-FontBuilder workbench (Lazarus LCL, Windows).
  ZFontBuilderLab.exe             open the workbench window
  ZFontBuilderLab.exe --demo      preselect Tahoma and run a quick 95 glyph sample build
  ZFontBuilderLab.exe --auto      run the built-in self check and exit 0/1
  ZFontBuilderLab.exe --version   print version and exit }
program ZFontBuilderLab;

{$mode delphi}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils, Z.FontBuilder.Types, ZFontBuilderLabForm;

var
  i: Integer;
  LabForm: TZFontBuilderLabForm;
begin
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), '--version') then
      begin
        try
          WriteLn(FBAppName, ' ', FBAppVersion, ' workbench');
        except
          { GUI-subsystem binaries may have no console attached }
        end;
        exit;
      end;
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := FBAppName + ' 字体构建器';
  Application.CreateForm(TZFontBuilderLabForm, LabForm);
  Application.Run;
end.
