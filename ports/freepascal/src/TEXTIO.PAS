unit TextIO;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}


interface

uses DosCompat, BGICompat, Globals, GameFiles;

procedure PrintLeft(Text: string);
procedure CheckIO;
procedure PrintRight(Text: string; MessageColor: Byte);
procedure WearWeapon(Damage: Byte);
procedure WearArmor(Damage: Byte);
procedure WeaponRating(Item: Byte; var Rating: ShortInt);
procedure ArmorRating(Item: Byte; var Rating: ShortInt);
procedure PrintRating(ItemKind, Item: Byte; Condition: ShortInt; MessageSide: Byte);
procedure FlushKeyboard;

implementation

procedure PrintLeft(Text: string);
begin
  SetColor(9);
  if LeftMessageLine <= 7 then
  begin
    OutTextXY(12, 125 + LeftMessageLine * 9, Text);
    LeftMessageLine := LeftMessageLine + 1;
  end
  else
  begin
    GetImage(12, 143, 631, 196, MessageScroll^);
    PutImage(12, 134, MessageScroll^, 0);
    PutImage(12, 188, BlankMessage^, 0);
    OutTextXY(12, 188, Text);
  end;
end;

procedure CheckIO;
var
  Key: Char;
begin
  case IOResult of
    0:
      Exit;
    2:
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'File not found');
      end;
    3:
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'Path not found');
      end;
    4:
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'File not open');
      end;
    153:
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'Unexpected end-of-file');
      end;
    240:
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'Disk write error');
      end;
    241:
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'Directory is full');
      end;
    else
      begin
        SetActivePage(0);
        ClearDevice;
        OutTextXY(0, 0, 'Unknown I/O error');
      end;
  end;
  SetColor(12);
  OutTextXY(0, 9, 'Press any key to EXIT');
  Key := ReadKey;
  CloseGraph;
  Halt;
end;

procedure PrintRight(Text: string; MessageColor: Byte);
begin
  case MessageColor of
    1:
      SetColor(11);
    2:
      SetColor(12);
    3:
      SetColor(14);
    4:
      SetColor(3);
    5:
      SetColor(4);
  end;
  if RightMessageLine <= 7 then
  begin
    OutTextXY(412, 117 + RightMessageLine * 9, Text);
    RightMessageLine := RightMessageLine + 1;
  end
  else
  begin
    GetImage(412, 135, 633, 188, MessageScroll^);
    PutImage(412, 126, MessageScroll^, 0);
    GetImage(412, 180, 633, 188, MessageScroll^);
    PutImage(412, 180, MessageScroll^, 1);
    OutTextXY(412, 180, Text);
  end;
end;

procedure WearWeapon(Damage: Byte);
begin
  if (Damage > 0) and (Damage < 35) then
    Player.Condition.Equipped := Player.Condition.Equipped - 1
  else
    if Damage > 34 then
      Player.Condition.Equipped := Player.Condition.Equipped - 2;
  if (Player.Condition.Equipped < 1) and (Player.Abilities.Weapon <> 0) then
  begin
    PrintRight('Your weapon breaks!!!', 1);
    Player.Condition.Equipped := 0;
    Player.Abilities.Weapon := 0;
  end;
end;

procedure WearArmor(Damage: Byte);
begin
  if Damage < 10 then
    Player.ArmorCondition := Player.ArmorCondition - 1
  else
    if Damage < 20 then
      Player.ArmorCondition := Player.ArmorCondition - 2
    else
      if Damage > 19 then
        Player.ArmorCondition := Player.ArmorCondition - 3;
  if (Player.ArmorCondition < 1) and (Player.Equipment.Armor <> 0) then
  begin
    PrintRight('Your armor falls apart!!!', 1);
    Player.ArmorCondition := 0;
    Player.Equipment.Armor := 0;
  end;
end;

procedure WeaponRating(Item: Byte; var Rating: ShortInt);
var
  BaseItem: Byte;
begin
  Rating := 0;
  if Item > 10 then
    BaseItem := Item mod 10
  else
    BaseItem := Item;
  case BaseItem of
    1:
      Rating := 45;
    2:
      Rating := 50;
    3:
      Rating := 55;
    4:
      Rating := 60;
    5:
      Rating := 70;
    6:
      Rating := 75;
    7:
      Rating := 80;
    8:
      Rating := 60;
    9:
      Rating := 45;
    0:
      Rating := 45;
  end;
  if Item > 10 then
    Rating := Rating + 15;
  if Item > 20 then
    Rating := Rating + 15;
  if Item > 30 then
    Rating := Rating + 17;
end;

procedure ArmorRating(Item: Byte; var Rating: ShortInt);
var
  BaseItem: Byte;
begin
  if Item > 10 then
    BaseItem := Item mod 10
  else
    BaseItem := Item;
  case BaseItem of
    1:
      Rating := 10;
    2:
      Rating := 30;
    3:
      Rating := 45;
    4:
      Rating := 55;
    5, 6:
      Rating := 65;
    7, 8, 9:
      Rating := 75;
    0:
      Rating := 80;
  end;
  if Item > 10 then
    Rating := Rating + 15;
  if Item > 20 then
    Rating := Rating + 15;
  if Item > 30 then
    Rating := Rating + 17;
end;

procedure PrintRating(ItemKind, Item: Byte; Condition: ShortInt; MessageSide: Byte);
var
  Description: string[9];
  FullCondition: ShortInt;
begin
  if ItemKind = 0 then
    ArmorRating(Item, FullCondition)
  else
    WeaponRating(Item, FullCondition);
  Description := 'Very Bad';
  if Condition > FullCondition div 6 then
    Description := 'Poor';
  if Condition > FullCondition div 3 then
    Description := 'Fair';
  if Condition > FullCondition div 2 then
    Description := 'Average';
  if Condition > Round(FullCondition / 1.4) then
    Description := 'Good';
  if Condition > Round(FullCondition / 1.2) then
    Description := 'Excellent!';
  if Condition > FullCondition then
    Description := 'Super!!!';
  if MessageSide = 1 then
    PrintRight(Description, 6)
  else
    PrintLeft(Description);
end;

procedure FlushKeyboard;
var
  Key: Char;
begin
  while KeyPressed do
    Key := ReadKey;
end;
end.
