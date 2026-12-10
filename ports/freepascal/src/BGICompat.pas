{ SPDX-License-Identifier: MIT }
unit BGICompat;
{$mode objfpc}{$H+}
interface
const CopyPut=0; XorPut=1; OrPut=2; AndPut=3; NotPut=4;
procedure InitGraph(var Driver, Mode: SmallInt; const DriverPath: ShortString);
procedure CloseGraph;
procedure ClearDevice;
procedure SetVisualPage(Page: SmallInt);
procedure SetPalette(Entry, Color: SmallInt);
function ImageSize(X1, Y1, X2, Y2: SmallInt): SizeUInt;
procedure GetImage(X1, Y1, X2, Y2: SmallInt; var Buffer);
procedure PutImage(X, Y: SmallInt; var Buffer; Operation: SmallInt);
procedure OutTextXY(X, Y: SmallInt; const Text: ShortString);
procedure OutText(const Text: ShortString);
function GetPixel(X,Y: SmallInt): Word;
procedure SetColor(Color: SmallInt);
procedure SetActivePage(Page: SmallInt);
procedure SetTextStyle(Font, Direction, Size: SmallInt);
procedure SetFillStyle(Pattern, Color: SmallInt);
procedure PutPixel(X, Y, Color: SmallInt);
procedure Line(X1, Y1, X2, Y2: SmallInt);
procedure Rectangle(X1, Y1, X2, Y2: SmallInt);
procedure FloodFill(X, Y, Border: SmallInt);
procedure MoveTo(X, Y: SmallInt);
implementation
uses Math;
{$linklib vampyr_native}
{$linklib SDL2}
{$ifdef windows}{$linklib msvcrt}{$endif}
{$ifdef unix}{$linklib c}{$linklib m}{$endif}
procedure NativeInit; cdecl; external name 'vp_init';
procedure NativeClose; cdecl; external name 'vp_close';
procedure NativeClear; cdecl; external name 'cleardevice';
procedure NativeVisual(Page: LongInt); cdecl; external name 'vp_setvisual';
procedure NativePalette(Entry,Color: LongInt); cdecl; external name 'vp_setpalette';
function NativeImageSize(X1,Y1,X2,Y2: LongInt): LongWord; cdecl; external name 'imagesize';
procedure NativeGetImage(X1,Y1,X2,Y2: LongInt; Buffer: Pointer); cdecl; external name 'getimage';
procedure NativePutImage(X,Y: LongInt; Buffer: Pointer; Operation: LongInt); cdecl; external name 'putimage';
procedure NativeTextXY(X,Y: LongInt; Text: PChar); cdecl; external name 'outtextxy';
procedure NativeText(Text: PChar); cdecl; external name 'outtext';
function NativePixel(X,Y: LongInt): LongWord; cdecl; external name 'getpixel';
procedure CSetColor(Color: LongInt); cdecl; external name 'setcolor';
procedure CSetActivePage(Page: LongInt); cdecl; external name 'setactivepage';
procedure CSetTextStyle(Font, Direction, Size: LongInt); cdecl; external name 'settextstyle';
procedure CSetFillStyle(Pattern, Color: LongInt); cdecl; external name 'setfillstyle';
procedure CPutPixel(X, Y, Color: LongInt); cdecl; external name 'putpixel';
procedure CLine(X1, Y1, X2, Y2: LongInt); cdecl; external name 'line';
procedure CRectangle(X1, Y1, X2, Y2: LongInt); cdecl; external name 'rectangle';
procedure CFloodFill(X, Y, Border: LongInt); cdecl; external name 'floodfill';
procedure CMoveTo(X, Y: LongInt); cdecl; external name 'moveto';
procedure InitGraph(var Driver, Mode: SmallInt; const DriverPath: ShortString);
begin
  { Native GUI libraries expect the C floating-point exception environment. }
  SetExceptionMask([exInvalidOp,exDenormalized,exZeroDivide,exOverflow,exUnderflow,exPrecision]);
  NativeInit;Driver:=3;Mode:=0
end;
procedure CloseGraph;
begin NativeClose end;
procedure ClearDevice;
begin NativeClear end;
procedure SetVisualPage(Page: SmallInt);
begin NativeVisual(Page) end;
procedure SetPalette(Entry,Color: SmallInt);
begin NativePalette(Entry,Color) end;
function ImageSize(X1,Y1,X2,Y2: SmallInt): SizeUInt;
var Width: LongInt;
begin
  { DOS BGI reserves whole eight-pixel groups. The title allocates for 22
    pixels and captures 23; both occupy the same DOS row allocation. }
  Width:=((LongInt(X2)-X1+1+7) div 8)*8;
  Result:=NativeImageSize(X1,Y1,X1+Width-1,Y2)
end;
procedure GetImage(X1,Y1,X2,Y2: SmallInt; var Buffer);
begin NativeGetImage(X1,Y1,X2,Y2,@Buffer) end;
procedure PutImage(X,Y: SmallInt; var Buffer;Operation: SmallInt);
begin NativePutImage(X,Y,@Buffer,Operation) end;
procedure OutTextXY(X,Y: SmallInt;const Text: ShortString);
var Value: AnsiString;
begin Value:=AnsiString(Text);NativeTextXY(X,Y,PChar(Value)) end;
procedure OutText(const Text: ShortString);
var Value: AnsiString;
begin Value:=AnsiString(Text);NativeText(PChar(Value)) end;
function GetPixel(X,Y: SmallInt): Word;
begin Result:=NativePixel(X,Y) end;
procedure SetColor(Color: SmallInt);
begin CSetColor(color) end;
procedure SetActivePage(Page: SmallInt);
begin CSetActivePage(page) end;
procedure SetTextStyle(Font, Direction, Size: SmallInt);
begin CSetTextStyle(font, direction, size) end;
procedure SetFillStyle(Pattern, Color: SmallInt);
begin CSetFillStyle(pattern, color) end;
procedure PutPixel(X, Y, Color: SmallInt);
begin CPutPixel(x, y, color) end;
procedure Line(X1, Y1, X2, Y2: SmallInt);
begin CLine(x1, y1, x2, y2) end;
procedure Rectangle(X1, Y1, X2, Y2: SmallInt);
begin CRectangle(x1, y1, x2, y2) end;
procedure FloodFill(X, Y, Border: SmallInt);
begin CFloodFill(x, y, border) end;
procedure MoveTo(X, Y: SmallInt);
begin CMoveTo(x, y) end;
end.
