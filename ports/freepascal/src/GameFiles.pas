{ SPDX-License-Identifier: MIT }
unit GameFiles;
{$mode objfpc}{$H+}
interface
var AssetDirectory, SaveDirectory: AnsiString;
    MuteRequested: Boolean;
procedure ValidatePlayerSave;
procedure AssignGameFile(var F: File; const Name: ShortString);
function GameFileName(const Name: AnsiString): AnsiString;
implementation
uses SysUtils;
function Option(const Name: AnsiString): AnsiString;
var I: LongInt;
begin
  Result:='';
  for I:=1 to System.ParamCount do
    if System.ParamStr(I)=Name then begin
      if I=System.ParamCount then raise Exception.Create('Missing value for '+Name);
      Exit(System.ParamStr(I+1));
    end;
end;
function FindInDirectory(const Directory, Name: AnsiString): AnsiString;
var Search: TSearchRec;
begin
  Result:=IncludeTrailingPathDelimiter(Directory)+Name;
  if FileExists(Result) then Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Directory)+'*',faAnyFile,Search)=0 then begin
    repeat
      if (Search.Attr and faDirectory=0) and SameText(Search.Name,Name) then begin
        Result:=IncludeTrailingPathDelimiter(Directory)+Search.Name;
        Break;
      end;
    until FindNext(Search)<>0;
    FindClose(Search);
  end;
end;
function GameFileName(const Name: AnsiString): AnsiString;
begin
  if ExtractFileName(Name)<>Name then raise Exception.Create('Game filename must be a basename: '+Name);
  if SameText(Name,'PLAYER.SAV') then Result:=FindInDirectory(SaveDirectory,'PLAYER.SAV')
  else Result:=FindInDirectory(AssetDirectory,Name);
end;
procedure ValidatePlayerSave;
var Search: TSearchRec; Name: AnsiString; WrongSize: Boolean;
begin
  Name:=GameFileName('PLAYER.SAV');
  if FindFirst(Name,faAnyFile,Search)=0 then begin
    WrongSize:=Search.Size<>77;FindClose(Search);
    if WrongSize then begin
      Writeln(StdErr,'PLAYER.SAV must be exactly 77 bytes; the existing file was not changed.');
      Halt(1);
    end;
  end;
end;
procedure AssignGameFile(var F: File; const Name: ShortString);
begin
  if GetEnvironmentVariable('VAMPYR_TRACE')<>'' then Writeln(StdErr,'file: ',GameFileName(AnsiString(Name)));
  System.Assign(F,GameFileName(AnsiString(Name)))
end;
procedure Configure;
var Path, ExecutableDir: AnsiString; I: LongInt;
begin
  for I:=1 to System.ParamCount do if System.ParamStr(I)='--help' then begin
    Writeln('Vampyr native Free Pascal port');
    Writeln('  --assets DIRECTORY   original DOS game files');
    Writeln('  --saves DIRECTORY    writable PLAYER.SAV directory');
    Writeln('  --mute               start with speaker sound disabled');
    Writeln('Environment: VAMPYR_FAST, VAMPYR_SEED; see ports/freepascal/README.md');
    Halt(0);
  end;
  MuteRequested:=False;
  for I:=1 to System.ParamCount do if System.ParamStr(I)='--mute' then MuteRequested:=True;
  AssetDirectory:=Option('--assets');
  if AssetDirectory='' then AssetDirectory:=GetEnvironmentVariable('VAMPYR_ASSETS');
  ExecutableDir:=ExtractFilePath(ExpandFileName(System.ParamStr(0)));
  if AssetDirectory='' then begin
    Path:=ExpandFileName('assets/original');
    if not FileExists(Path+DirectorySeparator+'WORLD.MAP') then Path:=ExecutableDir+'assets/original';
    if not FileExists(Path+DirectorySeparator+'WORLD.MAP') then Path:=ExecutableDir+'data';
    if not FileExists(Path+DirectorySeparator+'WORLD.MAP') then Path:=ExecutableDir+'../../../assets/original';
    AssetDirectory:=Path;
  end;
  AssetDirectory:=ExpandFileName(AssetDirectory);
  if not DirectoryExists(AssetDirectory) then raise Exception.Create('Asset directory missing; use --assets DIRECTORY');
  if not FileExists(FindInDirectory(AssetDirectory,'WORLD.MAP')) then raise Exception.Create('WORLD.MAP missing from asset directory');
  SaveDirectory:=Option('--saves');
  if SaveDirectory='' then SaveDirectory:=GetEnvironmentVariable('VAMPYR_SAVES');
  if SaveDirectory='' then SaveDirectory:=GetAppConfigDir(False);
  SaveDirectory:=ExpandFileName(SaveDirectory);
  if not ForceDirectories(SaveDirectory) then raise Exception.Create('Cannot create save directory: '+SaveDirectory);
  FileMode:=0;
end;
initialization
  try Configure except on E: Exception do begin Writeln(StdErr,E.Message);Halt(1) end end;
end.
