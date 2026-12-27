{ Z-FontBuilder MCP server entry: newline delimited JSON-RPC 2.0 over stdio }
program zfontbuilder_mcp;

{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Z.FontBuilder.MCP;

begin
  RunMCPServer;
end.
