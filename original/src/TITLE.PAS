unit Title;
{$S-,I-}

interface

uses Crt, Music, Graph, TextIO, BGIDRVR, Globals;

procedure SavePlayer;
procedure FadePalette(Mode: Byte);
procedure InitDisplay;

var
  TileImages: array[0..15] of Pointer absolute Globals.TileImages;
  ActorImages: array[0..7] of Pointer absolute Globals.ActorImages;
  ItemImages: array[0..24] of Pointer absolute Globals.ItemImages;

implementation

procedure ClearScrollText;
var
  I: Byte;
begin
  for I := 2 to 22 do
    PutImage(15 + I * 22, 121, ItemImages[I]^, 0);
end;

procedure InputName;
var
  C: Char;
  NamePos, Unused: Integer;
  SecretPrefix: Char;
  Flag: Byte;
begin
  Flag := 0;
  NamePos := 1;
  Player.Name := '          ';
  repeat
    C := ReadKey;
    SetColor(3);
    if (NamePos <= 10) and (C <> #8) and (C <> #13) then
    begin
      Player.Name[NamePos] := C;
      OutTextXY(NamePos * 8 + 245, 128, C);
      NamePos := NamePos + 1;
    end
    else
    begin
      if NamePos > 10 then
      begin
        if Screen.Keys.SoundOn <> 0 then
          Sound(400);
        Delay(4);
        NoSound;
      end;
      if (C = #8) and (NamePos > 1) then
      begin
        Player.Name[NamePos] := ' ';
        NamePos := NamePos - 1;
        SetColor(15);
        OutTextXY(NamePos * 8 + 245, 128, Player.Name[NamePos]);
      end;
    end;
  until C = #13;
  Player.Name[0] := #10;
  Player.Abilities.Skills.Values[1] := 0;
  if Flag <> 0 then
    Player.Abilities.Skills.Values[1] := 1;
  SecretPrefix := '2';
  if Player.Name = SecretPrefix + '.' + '0' + 'r' + 'o' + 't' + 'c' + 'i' + 'v' + #219 then
  begin
    Player.Name := 'Victor';
    Player.Abilities.Skills.Values[1] := 3;
  end;
  if Player.Name = SecretPrefix + '.' + '0' + 'n' + 'a' + 'i' + 'r' + 'b' + 'b' + #219 then
  begin
    Player.Name := 'Brian';
    Player.Abilities.Skills.Values[1] := 2;
  end;
end;

procedure InputRace;
var
  C: Char;
begin
  SetColor(3);
  repeat
    C := ReadKey;
    if C in ['H', 'h'] then
    begin
      OutTextXY(253, 138, 'Human');
      Player.Race := RaceHuman
    end;
    if C in ['E', 'e'] then
    begin
      OutTextXY(253, 138, 'Elf');
      Player.Race := RaceElf
    end;
    if C in ['D', 'd'] then
    begin
      OutTextXY(253, 138, 'Dwarf');
      Player.Race := RaceDwarf
    end;
    if C in ['C', 'c'] then
    begin
      OutTextXY(253, 138, 'Corantir');
      Player.Race := RaceCorantir
    end;
  until C in ['H', 'h', 'E', 'e', 'D', 'd', 'C', 'c'];
  case Player.Abilities.Skills.Values[1] of
    2:
      begin
        Player.Race := RaceBrian;
        Player.Abilities.Skills.Values[1] := 5
      end;
    3:
      begin
        Player.Race := RaceVictor;
        Player.Abilities.Skills.Values[1] := 5
      end;
  end;
end;

procedure RollAttributes;
var
  I, Total: Integer;
begin
  Randomize;
  for I := 1 to 6 do
    Player.Abilities.Attributes[I] := Random(17) + 3 + Player.Abilities.Skills.Values[1] * 2;
  if Player.Race = RaceElf then
  begin
    Player.Abilities.Attributes[2] := Player.Abilities.Attributes[2] + 2;
    Player.Abilities.Attributes[5] := Player.Abilities.Attributes[5] + 1;
    Player.Abilities.Attributes[1] := Player.Abilities.Attributes[1] - 1;
    Player.Abilities.Attributes[4] := Player.Abilities.Attributes[4] - 2;
  end;
  if Player.Race = RaceCorantir then
  begin
    Player.Abilities.Attributes[1] := Player.Abilities.Attributes[1] + 2;
    Player.Abilities.Attributes[4] := Player.Abilities.Attributes[4] + 1;
    Player.Abilities.Attributes[3] := Player.Abilities.Attributes[3] - 1;
    Player.Abilities.Attributes[5] := Player.Abilities.Attributes[5] - 2;
  end;
  if Player.Race = RaceVictor then
  begin
    Player.Abilities.Attributes[3] := Player.Abilities.Attributes[3] + 2;
    Player.Abilities.Attributes[6] := Player.Abilities.Attributes[6] + 1;
    Player.Abilities.Attributes[1] := Player.Abilities.Attributes[1] - 2;
    Player.Abilities.Attributes[2] := Player.Abilities.Attributes[2] - 1;
  end;
  repeat
    Total := 0;
    for I := 1 to 6 do
      Total := Player.Abilities.Attributes[I] + Total;
    if Total < 74 then
    begin
      I := Random(6) + 1;
      Player.Abilities.Attributes[I] := Player.Abilities.Attributes[I] + Random(2) + 1;
      I := Random(6) + 1;
      Player.Abilities.Attributes[I] := Player.Abilities.Attributes[I] + Random(3) + 1;
    end;
  until Total > 67;
  for I := 1 to 6 do
  begin
    if Player.Abilities.Attributes[I] < 3 then
      Player.Abilities.Attributes[I] := 3;
    if Player.Abilities.Attributes[I] > 20 then
      Player.Abilities.Attributes[I] := 20;
  end;
end;

procedure InitStats;
var
  I: Byte;
begin
  Player.MaximumHealth := Random(11) + 10 + Player.Abilities.Skills.Values[1] * 40;
  if Player.Abilities.Attributes[4] > 15 then
    Player.MaximumHealth := Player.Abilities.Attributes[4] - 14 + Player.MaximumHealth;
  Player.Health := Player.MaximumHealth;
  Player.Gold := Player.Abilities.Skills.Values[1] * 350 + 120;
  if Player.Abilities.Attributes[6] > 13 then
    Player.Gold := (Player.Abilities.Attributes[6] - 12) * 2 + Player.Gold;
  Player.Experience := 0;
  for I := 1 to 6 do
    Player.Equipment.Progress.MissionAndVictoryFlags[I] := 0;
  for I := 1 to 5 do
    Player.Equipment.Progress.Claims.MissionRewards[I] := 0;
  if Player.Abilities.Skills.Values[1] < 1 then
    Player.Abilities.Weapon := 1
  else
    Player.Abilities.Weapon := 5;
  if Player.Abilities.Skills.Values[1] < 1 then
    Player.Condition.Equipped := 15
  else
    Player.Condition.Equipped := 45;
  for I := 1 to 5 do
    Player.Condition.Pack[I] := 0;
  if Player.Abilities.Skills.Values[1] < 1 then
    Player.Equipment.Armor := 1
  else
    Player.Equipment.Armor := 3;
  if Player.Abilities.Skills.Values[1] < 1 then
    Player.ArmorCondition := 10
  else
    Player.ArmorCondition := 50;
  if Player.Abilities.Skills.Values[1] > 2 then
  begin
    Player.Abilities.Weapon := 37;
    Player.Equipment.Armor := 40;
    Player.Condition.Equipped := 100;
    Player.ArmorCondition := 100
  end;
  if Player.Abilities.Skills.Values[1] = 5 then
  begin
    Player.Condition.Pack[1] := 100;
    Player.Inventory.Backpack[1] := 38
  end
  else
    Player.Inventory.Backpack[1] := 0;
  for I := 2 to 9 do
    Player.Abilities.Skills.Values[I] := 1;
  Player.MaximumMana := Player.Abilities.Attributes[2];
  Player.Mana := Player.MaximumMana;
  for I := 1 to 4 do
    Player.Equipment.Progress.Special.Values[I] := 0;
  Player.WorldX := 42;
  Player.WorldY := 42;
  for I := 2 to 5 do
    Player.Inventory.Backpack[I] := 0;
  Player.Level := 1;
  Player.Inventory.EffectTurns := 0;
  Player.Effect := NoEffect;
end;

procedure PositionSkill(var Skill: Byte);
begin
  if Skill = 1 then
    MoveTo(280, 138);
  if Skill = 2 then
    MoveTo(280, 148);
  if Skill = 3 then
    MoveTo(280, 158);
  if Skill = 4 then
    MoveTo(280, 168);
  if Skill = 5 then
    MoveTo(280, 178);
  if Skill = 6 then
    MoveTo(447, 138);
  if Skill = 7 then
    MoveTo(447, 148);
  if Skill = 8 then
    MoveTo(447, 158);
  if Skill = 9 then
    MoveTo(447, 168);
end;

procedure DistributeSkills;
var
  C: Char;
  Number: string[3];
  Points: Integer;
  Skill: Byte;
begin
  Points := Player.Abilities.Skills.Values[1] * 80 + 180;
  Player.Abilities.Skills.Values[1] := 1;
  SetColor(1);
  OutTextXY(150, 128, 'Skill point(s) to distribute :');
  OutTextXY(420, 128, '(Use +/-)');
  OutTextXY(135, 138, 'F. Attack :');
  OutTextXY(135, 148, 'F. Defense :');
  OutTextXY(135, 158, 'M. Offensive :');
  OutTextXY(135, 168, 'M. Defensive :');
  OutTextXY(135, 178, 'M. Miscellaneous :');
  OutTextXY(310, 138, 'T. Lock Picking :');
  OutTextXY(310, 148, 'T. Climbing :');
  OutTextXY(310, 158, 'T. Stealing :');
  OutTextXY(310, 168, 'T. Perception :');
  Skill := 1;
  Str(Skill: 0, Number);
  SetColor(3);
  for Skill := 1 to 9 do
  begin
    PositionSkill(Skill);
    OutText(Number)
  end;
  Skill := 1;
  repeat
    SetColor(3);
    Str(Points: 0, Number);
    OutTextXY(390, 128, Number);
    PositionSkill(Skill);
    SetColor(0);
    Str(Player.Abilities.Skills.Values[Skill]: 0, Number);
    OutText(Number);
    C := ReadKey;
    if (C = '+') and (Player.Abilities.Skills.Values[Skill] < 100) and (Points > 0) then
    begin
      SetColor(15);
      PositionSkill(Skill);
      OutText(Number);
      Str(Points: 0, Number);
      OutTextXY(390, 128, Number);
      Player.Abilities.Skills.Values[Skill] := Player.Abilities.Skills.Values[Skill] + 1;
      Points := Points - 1;
      SetColor(3);
    end;
    if (C = '-') and (Player.Abilities.Skills.Values[Skill] > 1) then
    begin
      SetColor(15);
      PositionSkill(Skill);
      OutText(Number);
      Str(Points: 0, Number);
      OutTextXY(390, 128, Number);
      Player.Abilities.Skills.Values[Skill] := Player.Abilities.Skills.Values[Skill] - 1;
      Points := Points + 1;
      SetColor(3);
    end;
    if C = #13 then
    begin
      PositionSkill(Skill);
      SetColor(3);
      Str(Player.Abilities.Skills.Values[Skill]: 0, Number);
      OutText(Number);
      Skill := Skill + 1;
    end;
    if Skill = 10 then
      Skill := 1;
  until (Points = 0) and (C = #13);
  for Skill := 1 to 4 do
    Player.Abilities.BaseSkills.Values[Skill] := Player.Abilities.Skills.Values[Skill];
end;

procedure SavePlayer;
var
  F: file;
begin
  Assign(F, 'Player.Sav');
  Rewrite(F, PlayerRecordBytes);
  CheckIO;
  BlockWrite(F, Player.Name, 1);
  Close(F);
end;

procedure CreatePlayer;
var
  S: string[4];
  C: Char;
begin
  ClearScrollText;
  SetTextStyle(0, 0, 1);
  SetColor(1);
  OutTextXY(150, 128, 'Enter name :');
  InputName;
  SetColor(1);
  OutTextXY(150, 138, 'Race :');
  InputRace;
  RollAttributes;
  SetColor(1);
  OutTextXY(150, 149, 'Physical Strength :');
  Str(Player.Abilities.Attributes[1]: 0, S);
  SetColor(3);
  OutTextXY(310, 149, S);
  SetColor(1);
  OutTextXY(150, 159, 'Mental Strength :');
  Str(Player.Abilities.Attributes[2]: 0, S);
  SetColor(3);
  OutTextXY(310, 159, S);
  SetColor(1);
  OutTextXY(150, 169, 'Dexterity :');
  Str(Player.Abilities.Attributes[3]: 0, S);
  SetColor(3);
  OutTextXY(310, 169, S);
  SetColor(1);
  OutTextXY(150, 179, 'Constitution :');
  Str(Player.Abilities.Attributes[4]: 0, S);
  SetColor(3);
  OutTextXY(310, 179, S);
  SetColor(1);
  OutTextXY(375, 149, 'Charisma :');
  Str(Player.Abilities.Attributes[5]: 0, S);
  SetColor(3);
  OutTextXY(455, 149, S);
  SetColor(1);
  OutTextXY(375, 159, 'Luck :');
  Str(Player.Abilities.Attributes[6]: 0, S);
  SetColor(3);
  OutTextXY(455, 159, S);
  C := ReadKey;
  InitStats;
  ClearScrollText;
  SetColor(1);
  OutTextXY(150, 128, 'Life :');
  Str(Player.MaximumHealth: 0, S);
  SetColor(3);
  OutTextXY(250, 128, S);
  SetColor(1);
  OutTextXY(150, 138, 'Gold :');
  Str(Player.Gold: 0, S);
  SetColor(3);
  OutTextXY(250, 138, S);
  SetColor(1);
  OutTextXY(150, 158, 'Keep player ?');
  repeat
    C := ReadKey
  until C in ['N', 'Y', 'n', 'y'];
  if C in ['Y', 'y'] then
  begin
    ClearScrollText;
    DistributeSkills;
    ClearScrollText;
    GetDir(0, S);
    if (S[1] = 'A') or (S[1] = 'B') then
    begin
      Assign(GameFile, 'Enconter.set');
      Reset(GameFile, EncounterRecordBytes);
      if IOResult <> 0 then
      begin
        Close(GameFile);
        while IOResult <> 0 do
        begin
          SetColor(12);
          OutTextXY(150, 128, 'Please insert disk 2 in drive ' + S[1]);
          OutTextXY(150, 137, 'and press any key when ready...');
          C := ReadKey;
          Assign(GameFile, 'Enconter.set');
          Reset(GameFile, EncounterRecordBytes);
        end;
      end;
      Close(GameFile);
    end;
    SavePlayer;
  end;
  ClearScrollText;
end;

procedure LoadMainScroll;
var
  Pixels: array[1..25, 1..77] of Byte;
  X, Y: Byte;
begin
  Assign(GameFile, 'MScroll.Pic');
  Reset(GameFile, 1925);
  CheckIO;
  Seek(GameFile, 0);
  BlockRead(GameFile, Pixels, 1);
  Close(GameFile);
  for Y := 1 to 77 do
    for X := 1 to 25 do
    begin
      PutPixel(X * 2, Y + 85, Pixels[X, Y]);
      PutPixel(X * 2 + 1, Y + 85, Pixels[X, Y]);
    end;
  ImageSizeBytes := ImageSize(1, 1, 50, 80);
  for X := 0 to 15 do
  begin
    GetMem(TileImages[X], ImageSizeBytes);
    GetImage(1, 85, 50, X * 5 + 87, TileImages[X]^);
  end;
end;

procedure LoadScroll;
var
  Pixels: array[1..290, 1..77] of Byte;
  Y: Byte;
  X: Integer;
begin
  SetPalette(13, 0);
  SetPalette(5, 0);
  Assign(GameFile, 'Scroll.Pic');
  Reset(GameFile, 22330);
  CheckIO;
  Seek(GameFile, 0);
  BlockRead(GameFile, Pixels, 1);
  Close(GameFile);
  for Y := 1 to 77 do
    for X := 1 to 290 do
    begin
      PutPixel(X * 2, Y, Pixels[X, Y]);
      PutPixel(X * 2 + 1, Y, Pixels[X, Y]);
    end;
  ImageSizeBytes := ImageSize(1, 1, 22, 80);
  for X := 0 to 24 do
  begin
    GetMem(ItemImages[X], ImageSizeBytes);
    GetImage(X * 22, 1, X * 22 + 22, 80, ItemImages[X]^);
  end;
end;

procedure LoadPortraits;
var
  Pixels: array[1..25, 1..25] of Byte;
  Y, Index: Byte;
  X: Integer;
begin
  ImageSizeBytes := ImageSize(1, 1, 50, 25);
  Index := 1;
  repeat
    case Index of
      1:
        Assign(GameFile, 'Item.001');
      2:
        Assign(GameFile, 'Item.002');
      3:
        Assign(GameFile, 'Item.003');
      4:
        Assign(GameFile, 'Item.004');
      5:
        Assign(GameFile, 'Item.005');
      6:
        Assign(GameFile, 'Item.006');
      7:
        Assign(GameFile, 'Item.007');
    end;
    Reset(GameFile, 625);
    CheckIO;
    Seek(GameFile, 0);
    BlockRead(GameFile, Pixels, 1);
    Close(GameFile);
    for Y := 1 to 25 do
      for X := 1 to 25 do
      begin
        PutPixel(X * 2, Y, Pixels[X, Y]);
        PutPixel(X * 2 + 1, Y, Pixels[X, Y]);
      end;
    GetMem(ActorImages[Index], ImageSizeBytes);
    GetImage(2, 1, 51, 25, ActorImages[Index]^);
    Index := Index + 1;
  until Index = 8;
end;

procedure LoadTitle;
var
  Pixels: array[1..106, 1..99] of Byte;
  Y, Index, StartX, StartY, PixelX, PixelY: Byte;
  X: Integer;
begin
  Index := 1;
  SetFillStyle(1, 8);
  FloodFill(1, 1, 8);
  repeat
    case Index of
      1:
        begin
          StartX := 1;
          StartY := 1;
          Assign(GameFile, 'Title.001')
        end;
      2:
        begin
          StartX := 107;
          StartY := 1;
          Assign(GameFile, 'Title.002')
        end;
      3:
        begin
          StartX := 213;
          StartY := 1;
          Assign(GameFile, 'Title.003')
        end;
      4:
        begin
          StartX := 1;
          StartY := 100;
          Assign(GameFile, 'Title.004')
        end;
      5:
        begin
          StartX := 107;
          StartY := 100;
          Assign(GameFile, 'Title.005')
        end;
      6:
        begin
          StartX := 213;
          StartY := 100;
          Assign(GameFile, 'Title.006')
        end;
    end;
    Reset(GameFile, 10494);
    CheckIO;
    Seek(GameFile, 0);
    BlockRead(GameFile, Pixels, 1);
    Close(GameFile);
    for Y := StartY to StartY + 98 do
      for X := StartX to StartX + 105 do
      begin
        PixelX := X - StartX + 1;
        PixelY := Y - StartY + 1;
        if Pixels[PixelX, PixelY] <> 8 then
        begin
          PutPixel(X * 2, Y, Pixels[PixelX, PixelY]);
          PutPixel(X * 2 + 1, Y, Pixels[PixelX, PixelY]);
        end;
      end;
    Index := Index + 1;
  until Index = 7;
end;

function CheckMemory: Integer;
var
  Available: LongInt;
  Kilobytes: Integer;
begin
  ClrScr;
  TextColor(15);
  CheckMemory := 0;
  Available := MemAvail + 192500;
  Kilobytes := Available div 1000;
  Writeln('You have ', Kilobytes, 'k of memory available...');
  if Kilobytes < 256 then
  begin
    Writeln('Totally uncool!  You need at least 256k.');
    CheckMemory := 1;
  end
  else
    Writeln('Cool deal!!!');
  Delay(2000);
end;

procedure ParseParams(var ArgCount: Integer);
var
  Option: string[1];
  Unused: Integer;
begin
  if ArgCount = 2 then
  begin
    Option := ParamStr(2);
    if (Option = 'S') or (Option = 's') then
      Screen.Keys.SoundOn := 0;
    if (Option = 'Q') or (Option = 'q') then
      ArgCount := 0;
  end;
  Option := ParamStr(1);
  if (Option = 'Q') or (Option = 'q') then
    ArgCount := 0;
  if (Option = 'S') or (Option = 's') then
    Screen.Keys.SoundOn := 0;
end;

procedure ShowCredits;
var
  C, TextChar: Char;
begin
  ClearScrollText;
  SetColor(8);
  Rectangle(134, 129, 186, 155);
  Rectangle(442, 129, 494, 155);
  Rectangle(135, 129, 187, 155);
  Rectangle(443, 129, 495, 155);
  PutImage(136, 130, ActorImages[1]^, 0);
  PutImage(444, 130, ActorImages[2]^, 0);
  SetColor(1);
  TextChar := ' ';
  OutTextXY(160, 129, TextChar + ' ' + ' ' + ' ' + ' ' + 'P' + 'R' + 'O' + 'G' + 'R' + 'A' + 'M' + 'M' + 'E'
    + 'R' + 'S' + ' ' + '&' + ' ' + 'G' + 'A' + 'M' + 'E' + ' ' + 'D' + 'E' + 'S' + 'I' + 'G' + 'N' + 'E'
    + 'R' + 'S');
  SetColor(0);
  OutTextXY(160, 139, TextChar + ' ' + ' ' + ' ' + ' ' + ' ' + 'V' + 'i' + 'c' + 't' + 'o' + 'r' + ' ' + 'S'
    + 'h' + 'a' + 'o' + ' ' + ' ' + ' ' + 'B' + 'r' + 'i' + 'a' + 'n' + ' ' + 'W' + 'e' + 's' + 't' + 'o'
    + 'n');
  SetColor(1);
  OutTextXY(160, 149, TextChar + ' ' + ' ' + ' ' + ' ' + ' ' + 'Q' + 'U' + 'I' + 'L' + 'I' + 'N' + 'O' + 'R'
    + ' ' + 'L' + 'A' + 'N' + 'D' + ' ' + '&' + ' ' + 'S' + 'T' + 'O' + 'R' + 'Y' + ' ' + 'P' + 'L' + 'O'
    + 'T');
  SetColor(0);
  OutTextXY(160, 159, TextChar + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'A'
    + 'l' + 'e' + 'x' + ' ' + 'M' + 'o' + 'f' + 'f' + 'e' + 't' + 't');
  SetColor(1);
  OutTextXY(160, 169, TextChar + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'L' + 'A'
    + 'N' + 'D' + ' ' + 'M' + 'A' + 'P' + ' ' + 'E' + 'N' + 'T' + 'R' + 'Y');
  SetColor(0);
  OutTextXY(160, 179, '             Erik Naylor');
  C := ReadKey;
  ClearScrollText;
  SetColor(8);
  Rectangle(283, 131, 335, 157);
  Rectangle(284, 131, 336, 157);
  PutImage(285, 132, ActorImages[4]^, 0);
  SetColor(1);
  OutTextXY(160, 131, TextChar + ' ' + 'G' + 'R' + 'A' + 'P' + 'H' + 'I' + 'C' + 'S' + ' ' + '&' + ' ' + ' '
    + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'M' + 'U'
    + 'S' + 'I' + 'C' + ' ' + '&');
  TextChar := 'T';
  OutTextXY(160, 141, TextChar + 'I' + 'T' + 'L' + 'E' + ' ' + 'S' + 'C' + 'R' + 'E' + 'E' + 'N' + ' ' + ' '
    + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'D' + 'O' + 'C' + 'U'
    + 'M' + 'E' + 'N' + 'T' + 'S');
  SetColor(0);
  TextChar := 'B';
  OutTextXY(160, 151, TextChar + 'r' + 'i' + 'a' + 'n' + ' ' + 'W' + 'e' + 's' + 't' + 'o' + 'n' + ' ' + ' '
    + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'V' + 'i' + 'c' + 't' + 'o'
    + 'r' + ' ' + 'S' + 'h' + 'a' + 'o');
  SetColor(1);
  TextChar := ' ';
  OutTextXY(160, 163, TextChar + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'S' + 'P'
    + 'E' + 'C' + 'I' + 'A' + 'L' + ' ' + 'T' + 'H' + 'A' + 'N' + 'K' + 'S');
  SetColor(8);
  Rectangle(145, 160, 197, 186);
  Rectangle(433, 160, 485, 186);
  Rectangle(146, 160, 198, 186);
  Rectangle(432, 160, 484, 186);
  PutImage(147, 161, ActorImages[5]^, 0);
  PutImage(434, 161, ActorImages[3]^, 0);
  SetColor(0);
  OutTextXY(160, 173, TextChar + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'D' + 'a' + 'n' + 'a' + ' ' + 'K' + 'r'
    + 'u' + 'p' + 'a' + ' ' + ' ' + ' ' + 'M' + 'a' + 't' + 't' + ' ' + 'S' + 'i' + 'c' + 'k' + 'l' + 'e');
  TextChar := 'K';
  OutTextXY(265, 183, TextChar + 'e' + 'n' + ' ' + 'H' + 'u' + 'm' + 'r' + 'i' + 'c' + 'h');
  C := ReadKey;
  ClearScrollText;
end;

procedure MainMenu;
var
  I, Unused: Byte;
  TextChar, C: Char;
begin
  SetActivePage(0);
  for I := 0 to 15 do
  begin
    PutImage(15, 196 - I * 5, TileImages[I]^, 0);
    Delay(100);
  end;
  ImageSizeBytes := ImageSize(1, 1, 50, 80);
  for I := 0 to 14 do
    FreeMem(TileImages[I], ImageSizeBytes);
  if KeyPressed then
  begin
    SetPalette(13, 23);
    SetPalette(5, 22)
  end;
  for I := 0 to 24 do
  begin
    PutImage(I * 22 + 37, 121, TileImages[15]^, 0);
    PutImage(I * 22 + 15, 121, ItemImages[I]^, 0);
  end;
  PutImage(I * 22 + 37, 121, TileImages[15]^, 0);
  FreeMem(TileImages[15], ImageSizeBytes);
  if Screen.Keys.SoundOn <> 0 then
    TitleSong
  else
    Delay(2000);
  SetPalette(13, 23);
  SetPalette(5, 22);
  repeat
    SetColor(8);
    Rectangle(159, 142, 211, 168);
    Rectangle(158, 142, 210, 168);
    Rectangle(419, 142, 471, 168);
    Rectangle(418, 142, 470, 168);
    PutImage(160, 143, ActorImages[6]^, 0);
    PutImage(420, 143, ActorImages[6]^, 0);
    SetColor(0);
    TextChar := 'V';
    OutTextXY(267, 125, TextChar + 'E' + 'R' + 'S' + 'I' + 'O' + 'N' + ' ' + '2' + '.' + '0');
    OutTextXY(235, 140, '[J]ourney Onward');
    OutTextXY(235, 153, '[C]reate a New Player');
    OutTextXY(235, 166, '[A]cknowledgements');
    TextChar := 'C';
    OutTextXY(100, 181, TextChar + 'o' + 'p' + 'y' + 'r' + 'i' + 'g' + 'h' + 't' + ' ' + '(' + 'C' + ')' + ' '
      + '1' + '9' + '8' + '9' + ',' + '1' + '9' + '9' + '0' + ' ' + 'b' + 'y' + ' ' + 'B' + 'r' + 'i' + 'a'
      + 'n' + ' ' + 'W' + 'e' + 's' + 't' + 'o' + 'n' + ',' + ' ' + 'V' + 'i' + 'c' + 't' + 'o' + 'r' + ' '
      + 'S' + 'h' + 'a' + 'o');
    C := ReadKey;
    if UpCase(C) = 'C' then
      CreatePlayer;
    if UpCase(C) = 'A' then
      ShowCredits;
  until UpCase(C) = 'J';
  ClearScrollText;
  SetColor(8);
  Rectangle(149, 142, 201, 168);
  Rectangle(148, 142, 200, 168);
  Rectangle(437, 142, 489, 168);
  Rectangle(436, 142, 488, 168);
  PutImage(150, 143, ActorImages[7]^, 0);
  PutImage(438, 143, ActorImages[7]^, 0);
  SetColor(0);
  OutTextXY(210, 143, 'Prepare for your adventure!!');
  OutTextXY(210, 153, '         BEWARE!!');
end;

procedure FadePalette(Mode: Byte);
var
  I: Byte;
begin
  case Mode of
    FadeOut:
      for I := 15 downto 1 do
      begin
        SetPalette(I, 0);
        Delay(100)
      end;
    FadeIn:
      begin
        for I := 1 to 7 do
        begin
          SetPalette(I, I);
          Delay(100)
        end;
        for I := 8 to 15 do
        begin
          SetPalette(I, I + 16);
          Delay(100)
        end;
      end;
  end;
end;

procedure InitDisplay;
var
  Unused, D, M: Integer;
  TextChar: Char;
begin
  Screen.Keys.SoundOn := 1;
  D := CheckMemory;
  if D = 1 then
    Halt;
  D := 3;
  M := 0;
  if RegisterBGIDriver(@EGAVGADriver) >= 0 then
  begin
    InitGraph(D, M, '');
    ClearDevice;
    M := ParamCount;
    if M > 0 then
    begin
      ParseParams(M);
      if M = 0 then
      begin
        SetColor(14);
        TextChar := '-';
        OutTextXY(269, 80, TextChar + 'V' + ' ' + 'A' + ' ' + 'M' + ' ' + 'P' + ' ' + 'Y' + ' ' + 'R' + '-');
        TextChar := 'C';
        OutTextXY(100, 90, TextChar + 'o' + 'p' + 'y' + 'r' + 'i' + 'g' + 'h' + 't' + ' ' + '(' + 'C' + ')'
          + ' ' + '1' + '9' + '8' + '9' + ',' + '1' + '9' + '9' + '0' + ' ' + 'b' + 'y' + ' ' + 'B' + 'r'
          + 'i' + 'a' + 'n' + ' ' + 'W' + 'e' + 's' + 't' + 'o' + 'n' + ',' + ' ' + 'V' + 'i' + 'c' + 't'
          + 'o' + 'r' + ' ' + 'S' + 'h' + 'a' + 'o');
        TextChar := 'V';
        OutTextXY(276, 100, TextChar + 'e' + 'r' + 's' + 'i' + 'o' + 'n' + ' ' + '2' + '.' + '0');
        Exit;
      end;
    end;
    SetVisualPage(1);
    SetActivePage(1);
    SetColor(14);
    TextChar := 'L';
    OutTextXY(276, 85, TextChar + 'o' + 'a' + 'd' + 'i' + 'n' + 'g' + '.' + '.' + '.');
    SetActivePage(0);
    LoadTitle;
    FadePalette(FadeOut);
    SetVisualPage(0);
    Delay(500);
    FadePalette(FadeIn);
    if Screen.Keys.SoundOn <> 0 then
      ScarySound;
    SetColor(14);
    OutTextXY(253, 139, 'Please wait...');
    SetActivePage(1);
    LoadMainScroll;
    LoadScroll;
    ClearDevice;
    LoadPortraits;
    MainMenu;
    ImageSizeBytes := ImageSize(1, 1, 22, 80);
    for D := 0 to 24 do
      FreeMem(ItemImages[D], ImageSizeBytes);
    ImageSizeBytes := ImageSize(1, 1, 50, 25);
    for D := 1 to 7 do
      FreeMem(ActorImages[D], ImageSizeBytes);
  end;
end;
end.
