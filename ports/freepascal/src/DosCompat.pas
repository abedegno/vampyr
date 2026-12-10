{ SPDX-License-Identifier: MIT }
unit DosCompat;
{$mode objfpc}{$H+}
interface
var
  CheckBreak, CheckEOF, DirectVideo, CheckSnow: Byte;
procedure Delay(Milliseconds: Word);
procedure Sound(Frequency: LongInt);
procedure NoSound;
function KeyPressed: Boolean;
function ReadKey: Char;
procedure Randomize;
implementation
uses SysUtils;
{$linklib vampyr_native}
procedure NativeDelay(Milliseconds: LongWord); cdecl; external name 'vp_delay';
procedure NativeSound(Frequency: LongInt); cdecl; external name 'vp_sound';
function NativeKeyPressed: LongInt; cdecl; external name 'vp_keypressed';
function NativeReadKey: LongInt; cdecl; external name 'vp_readkey';
function NativeQuit: LongInt; cdecl; external name 'vp_quit';
procedure NativeClose; cdecl; external name 'vp_close';
procedure Delay(Milliseconds: Word);
begin
  NativeDelay(Milliseconds);
  if NativeQuit<>0 then Halt(0);
end;
procedure Sound(Frequency: LongInt);
begin NativeSound(Frequency) end;
procedure NoSound;
begin NativeSound(0) end;
function KeyPressed: Boolean;
begin
  Result:=NativeKeyPressed<>0;
  if NativeQuit<>0 then Halt(0);
end;
function ReadKey: Char;
var Value: LongInt;
begin
  Value:=NativeReadKey;
  if Value=-2 then Halt(2);
  if Value<0 then Halt(0);
  Result:=Chr(Value);
end;
procedure Randomize;
var Value: String; Seed, Error: LongInt;
begin
  Value:=GetEnvironmentVariable('VAMPYR_SEED');
  if Value='' then System.Randomize
  else begin Val(Value,Seed,Error);if Error<>0 then raise Exception.Create('Invalid VAMPYR_SEED');RandSeed:=Seed end;
end;
finalization
  NativeClose;
end.
