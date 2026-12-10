unit Combat;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}


interface

uses BGICompat, DosCompat, TextIO, Music, Globals, GameFiles;

type
  TItemName = string[13];
  PWanderingMonster = ^TWanderingMonster;
  TWanderingMonster = Globals.TWanderingMonster;
  PMapCharacter = ^TMapCharacter;
  TMapCharacter = Globals.TMapCharacter;
  TCombatant = record
    X, Y, Health, Kind: Byte
  end;
  TCombatants = array[1..8] of TCombatant;
  TMonsterInfo = Globals.TEnemyTemplate;

var
  ItemImages: array[0..100] of Pointer absolute Globals.ItemImages;
  ActorImages: array[0..20] of Pointer absolute Globals.ActorImages;
  EnemyTemplates: array[0..12] of TMonsterInfo absolute Globals.EnemyTemplates;

procedure DrawStatsText(Mode: Byte);
procedure UpdateStats(Mode: Byte);
procedure DrawStatsPanel;
procedure DescribeWeapon(Item: Byte; var Name: TItemName; var Rating, Bonus: Byte);
procedure DescribeArmor(Item: Byte; var Name: TItemName; var Rating: Byte);
procedure WeaponValue(Item: Byte; var Value: Integer);
procedure ArmorValue(Item: Byte; var Value: Integer);
function AdjacentCharacter(var Entity: PMapCharacter): Boolean;
function CheckOutdoorContact(var Entity: PWanderingMonster): Boolean;
function AdjacentMonster(var Entity: PWanderingMonster): Boolean;
procedure ResetStatusEffects;
function ResolveCombat(var Kind, State, MonsterCount: Byte): Byte;

implementation

procedure DrawStatsText(Mode: Byte);
var
  Name, Temp: TItemName;
  I, Bonus: Byte;
begin
  SetColor(3);
  if Mode = 2 then
  begin
    OutTextXY(342, 40, Player.Name);
    case Player.Race of
      RaceHuman:
        Name := 'Human';
      RaceDwarf:
        Name := 'Dwarf';
      RaceElf:
        Name := 'Elf';
      RaceCorantir:
        Name := 'Corintir';
      RaceVictor, RaceBrian:
        Name := 'Superior';
    end;
    OutTextXY(342, 50, Name);
    DescribeWeapon(Player.Abilities.Weapon, Name, I, Bonus);
    OutTextXY(342, 100, Name);
    DescribeArmor(Player.Equipment.Armor, Name, I);
    OutTextXY(342, 110, Name);
    for I := 1 to 6 do
    begin
      Str(Player.Abilities.Attributes[I], Name);
      OutTextXY(587, I * 10 + 40, Name);
    end;
    Str(Player.Level, Temp);
    OutTextXY(587, 40, Temp);
    SetColor(15);
    case Player.Effect of
      WizardEye:
        OutTextXY(470, 110, 'Wizard Eye');
      MysticalBoost:
        OutTextXY(470, 110, 'Mystical Boost');
      Heroism:
        OutTextXY(470, 110, 'Heroism');
      SpellProtection:
        OutTextXY(470, 110, 'Spell Protection');
      Shield:
        OutTextXY(470, 110, 'Shield');
      IronSkin:
        OutTextXY(470, 110, 'Iron Skin');
    end;
    SetColor(3);
    if Player.Equipment.Progress.Special.BlueRose = 1 then
    begin
      SetColor(9);
      OutTextXY(470, 120, 'Blue Rose');
      SetColor(3);
    end;
  end;
  if Player.Health < 11 then
    SetColor(14);
  if Player.Health < 6 then
    SetColor(12);
  Str(Player.Health, Name);
  Str(Player.MaximumHealth, Temp);
  OutTextXY(342, 60, Name + '/' + Temp);
  SetColor(3);
  Str(Player.Mana, Name);
  Str(Player.MaximumMana, Temp);
  OutTextXY(342, 70, Name + '/' + Temp);
  Str(Player.Experience, Name);
  OutTextXY(342, 80, Name);
  Str(Player.Gold, Name);
  OutTextXY(342, 90, Name);
end;

procedure UpdateStats(Mode: Byte);
var
  EraseImage: Pointer;
begin
  case Mode of
    1:
      begin
        ImageSizeBytes := ImageSize(342, 60, 462, 96);
        GetMem(EraseImage, ImageSizeBytes);
        GetImage(342, 60, 462, 96, EraseImage^);
        PutImage(342, 60, EraseImage^, 1);
        FreeMem(EraseImage, ImageSizeBytes);
      end;
    2:
      begin
        ImageSizeBytes := ImageSize(342, 40, 462, 116);
        GetMem(EraseImage, ImageSizeBytes);
        GetImage(342, 40, 462, 116, EraseImage^);
        PutImage(342, 40, EraseImage^, 1);
        FreeMem(EraseImage, ImageSizeBytes);
        ImageSizeBytes := ImageSize(586, 40, 610, 126);
        GetMem(EraseImage, ImageSizeBytes);
        GetImage(586, 40, 610, 126, EraseImage^);
        PutImage(586, 40, EraseImage^, 1);
        FreeMem(EraseImage, ImageSizeBytes);
        ImageSizeBytes := ImageSize(470, 110, 610, 120);
        GetMem(EraseImage, ImageSizeBytes);
        GetImage(470, 110, 610, 120, EraseImage^);
        PutImage(470, 110, EraseImage^, 1);
        FreeMem(EraseImage, ImageSizeBytes);
      end;
  end;
  DrawStatsText(Mode);
end;

procedure DrawStatsPanel;
begin
  SetTextStyle(0, 0, 1);
  SetColor(8);
  OutTextXY(280, 40, 'Name  :');
  OutTextXY(280, 50, 'Race  :');
  OutTextXY(280, 60, 'Life  :');
  OutTextXY(280, 70, 'Magic :');
  OutTextXY(280, 80, 'X.P.  :');
  OutTextXY(280, 90, 'Gold  :');
  OutTextXY(280, 100, 'Weapon:');
  OutTextXY(280, 110, 'Armor :');
  OutTextXY(470, 50, 'Phy. Strength:');
  OutTextXY(470, 60, 'Men. Strength:');
  OutTextXY(470, 70, 'Dexterity    :');
  OutTextXY(470, 80, 'Constitution :');
  OutTextXY(470, 90, 'Charisma     :');
  OutTextXY(470, 100, 'Luck         :');
  OutTextXY(470, 40, 'Level        :');
  DrawStatsText(2);
end;

procedure DescribeWeapon(Item: Byte; var Name: TItemName; var Rating, Bonus: Byte);
var
  BonusText: string[1];
begin
  Bonus := 0;
  if (Item > 10) and (Item < 21) then
  begin
    Bonus := 1;
    Item := Item mod 10;
  end;
  if (Item > 20) and (Item < 31) then
  begin
    Bonus := 2;
    Item := Item mod 10;
  end;
  if (Item > 30) and (Item < 41) then
  begin
    Bonus := 3;
    Item := Item mod 10;
  end;
  case Item of
    1:
      begin
        Name := 'Dagger';
        Rating := Random(3) + 2;
      end;
    2:
      begin
        Name := 'Staff';
        Rating := Random(4) + 1;
      end;
    3:
      begin
        Name := 'Mace';
        Rating := Random(5) + 2;
      end;
    4:
      begin
        Name := 'Morn. Star';
        Rating := Random(6) + 3;
      end;
    5:
      begin
        Name := 'Axe';
        Rating := Random(6) + 2;
      end;
    6:
      begin
        Name := 'Long Sword';
        Rating := Random(9) + 2;
      end;
    7:
      begin
        Name := '2H Sword';
        Rating := Random(13) + 3;
      end;
    8:
      begin
        Name := 'Long Bow';
        Rating := Random(7) + 1;
      end;
    9:
      begin
        Name := 'Sling';
        Rating := Random(5) + 1;
      end;
    0, 10:
      begin
        if (Item = 0) and (Bonus = 0) then
        begin
          Name := 'Hands';
          Rating := Random(2) + 1;
        end
        else
        begin
          Name := 'Club';
          Rating := Random(6) + 1;
        end;
      end;
    41:
      begin
        Name := 'Slime';
        Rating := Random(2) + 1;
      end;
    42:
      begin
        Name := 'Bite';
        Rating := Random(3) + 1;
      end;
    43:
      begin
        Name := 'Big Bite';
        Rating := Random(6) + 2;
      end;
    44:
      begin
        Name := 'Giant Bite';
        Rating := Random(8) + 3;
      end;
    45:
      begin
        Name := 'Fist';
        Rating := Random(3) + 1;
      end;
    46:
      begin
        Name := 'Big Fist';
        Rating := Random(5) + 2;
      end;
    47:
      begin
        Name := 'Giant Fist';
        Rating := Random(11) + 5;
      end;
    48:
      begin
        Name := 'Claws';
        Rating := Random(3) + 2;
      end;
    49:
      begin
        Name := 'Big Claws';
        Rating := Random(7) + 2;
      end;
    50:
      begin
        Name := 'Giant Claws';
        Rating := Random(13) + 3;
      end;
    51:
      begin
        Name := 'Vampire Touch';
        Rating := Random(10) + 3;
      end;
    52:
      begin
        Name := 'Vampyr Touch';
        Rating := Random(16) + 5;
      end;
    53:
      begin
        Name := 'Big Broom';
        Rating := Random(21) + 100;
      end;
  end;
  if Bonus > 0 then
  begin
    Str(Bonus, BonusText);
    Name := Name + ' +' + BonusText;
    Rating := Rating + Bonus * 2 + 1;
    if Player.Abilities.Strength > 17 then
      Rating := Rating + (17 - Player.Abilities.Strength);
  end;
end;

procedure DescribeArmor(Item: Byte; var Name: TItemName; var Rating: Byte);
var
  BonusText: string[1];
  Bonus: Byte;
begin
  Bonus := 0;
  if (Item > 10) and (Item < 21) then
  begin
    Bonus := 1;
    Item := Item mod 10;
  end;
  if (Item > 20) and (Item < 31) then
  begin
    Bonus := 2;
    Item := Item mod 10;
  end;
  if (Item > 30) and (Item < 41) then
  begin
    Bonus := 3;
    Item := Item mod 10;
  end;
  case Item of
    1:
      begin
        Name := 'Cloth';
        Rating := 3;
      end;
    2:
      begin
        Name := 'Padded';
        Rating := 6;
      end;
    3:
      begin
        Name := 'Leather';
        Rating := 10;
      end;
    4:
      begin
        Name := 'Studded';
        Rating := 13;
      end;
    5:
      begin
        Name := 'Ring Mail';
        Rating := 17;
      end;
    6:
      begin
        Name := 'Scale M.';
        Rating := 20;
      end;
    7:
      begin
        Name := 'Chain M.';
        Rating := 25;
      end;
    8:
      begin
        Name := 'Splint M.';
        Rating := 30;
      end;
    9:
      begin
        Name := 'Plate M.';
        Rating := 33;
      end;
    0, 10:
      begin
        if (Item = 0) and (Bonus = 0) then
        begin
          Name := 'Nude';
          Rating := 0;
        end
        else
        begin
          Name := 'Full Plate';
          Rating := 35;
        end;
      end;
    41:
      begin
        Name := 'Bones';
        Rating := 10;
      end;
    42:
      begin
        Name := 'Thick Skin';
        Rating := 13;
      end;
    43:
      begin
        Name := 'Transparency';
        Rating := 30;
      end;
    44:
      begin
        Name := 'Fur';
        Rating := 6;
      end;
    45:
      begin
        Name := 'Thick Fur';
        Rating := 15;
      end;
    46:
      begin
        Name := 'Scales';
        Rating := 27;
      end;
    47:
      begin
        Name := 'Magic Robe';
        Rating := 25;
      end;
    48:
      begin
        Name := 'Hard Bark';
        Rating := 23;
      end;
    49:
      begin
        Name := 'Slime Coating';
        Rating := 5;
      end;
  end;
  if Bonus > 0 then
    Rating := Rating + Bonus * 4;
  if Bonus > 0 then
  begin
    Str(Bonus, BonusText);
    Name := Name + ' +' + BonusText;
  end;
end;

procedure WeaponValue(Item: Byte; var Value: Integer);
var
  Bonus: Byte;
  AdjustedPrice: Real;
begin
  Value := 0;
  Bonus := 0;
  if (Item > 10) and (Item < 21) then
  begin
    Bonus := 1;
    Item := Item mod 10;
  end;
  if (Item > 20) and (Item < 31) then
  begin
    Bonus := 2;
    Item := Item mod 10;
  end;
  if (Item > 30) and (Item < 41) then
  begin
    Bonus := 3;
    Item := Item mod 10;
  end;
  case Item of
    1:
      Value := 10;
    2:
      Value := 5;
    3:
      Value := 25;
    4:
      Value := 45;
    5:
      Value := 30;
    6:
      Value := 55;
    7:
      Value := 75;
    8:
      Value := 40;
    9:
      Value := 25;
    0, 10:
      Value := 20;
  end;
  case Bonus of
    1:
      Value := Value + 150;
    2:
      Value := Value + 300;
    3:
      Value := Value + 500;
  end;
  AdjustedPrice := Value + Value * ((Player.Abilities.Charisma - 10) / 100);
  Value := Round(AdjustedPrice);
end;

procedure ArmorValue(Item: Byte; var Value: Integer);
var
  Bonus: Byte;
  AdjustedPrice: Real;
begin
  Bonus := 0;
  Value := 0;
  if (Item > 10) and (Item < 21) then
  begin
    Bonus := 1;
    Item := Item mod 10;
  end;
  if (Item > 20) and (Item < 31) then
  begin
    Bonus := 2;
    Item := Item mod 10;
  end;
  if (Item > 30) and (Item < 41) then
  begin
    Bonus := 3;
    Item := Item mod 10;
  end;
  case Item of
    1:
      Value := 5;
    2:
      Value := 15;
    3:
      Value := 25;
    4:
      Value := 40;
    5:
      Value := 60;
    6:
      Value := 75;
    7:
      Value := 100;
    8:
      Value := 150;
    9:
      Value := 200;
    0, 10:
      Value := 300;
  end;
  case Bonus of
    1:
      Value := Value + 200;
    2:
      Value := Value + 500;
    3:
      Value := Value + 1000;
  end;
  AdjustedPrice := Value + Value * ((Player.Abilities.Charisma - 10) / 100);
  Value := Round(AdjustedPrice);
end;

procedure DrawCombatStats;
var
  Name: TItemName;
  Rating, Bonus: Byte;
begin
  SetColor(0);
  OutTextXY(480, 40, #219#219#219#219#219#219);
  OutTextXY(480, 50, #219#219#219#219#219#219#219#219#219#219#219);
  OutTextXY(480, 60, #219#219#219#219#219#219);
  OutTextXY(480, 80, #219#219#219#219#219#219#219#219#219#219#219#219#219);
  OutTextXY(480, 90, #219#219#219#219#219#219#219#219#219#219#219#219#219);
  OutTextXY(470, 110, #219#219#219#219#219#219#219#219#219#219#219#219#219#219#219#219);
  SetColor(15);
  OutTextXY(480, 30, Player.Name);
  if Player.Health < 11 then
    SetColor(14);
  if Player.Health < 6 then
    SetColor(4);
  Str(Player.Health, Name);
  OutTextXY(480, 40, Name);
  SetColor(15);
  Str(Player.Experience, Name);
  OutTextXY(480, 50, Name);
  Str(Player.Mana, Name);
  OutTextXY(480, 60, Name);
  DescribeWeapon(Player.Abilities.Weapon, Name, Rating, Bonus);
  OutTextXY(480, 80, Name);
  DescribeArmor(Player.Equipment.Armor, Name, Rating);
  OutTextXY(480, 90, Name);
  case Player.Effect of
    WizardEye:
      OutTextXY(470, 110, 'Wizard Eye');
    MysticalBoost:
      OutTextXY(470, 110, 'Magical Boost');
    Heroism:
      OutTextXY(470, 110, 'Heroism');
    SpellProtection:
      OutTextXY(470, 110, 'Spell Protection');
    Shield:
      OutTextXY(470, 110, 'Shield');
    IronSkin:
      OutTextXY(470, 110, 'Iron Skin');
    Confusion:
      OutTextXY(470, 110, 'Confusion');
    TimeDelay:
      OutTextXY(470, 110, 'Time Delay');
  end;
end;

procedure BuildCombatScreen;
var
  X, Y: Byte;
begin
  SetActivePage(1);
  ClearDevice;
  SetColor(1);
  Rectangle(0, 0, 639, 199);
  Rectangle(1, 0, 638, 199);
  Rectangle(4, 2, 635, 197);
  Rectangle(5, 2, 634, 197);
  Line(4, 14, 635, 14);
  Line(4, 16, 635, 16);
  Line(402, 16, 402, 197);
  Line(403, 16, 403, 197);
  Line(406, 16, 406, 197);
  Line(407, 16, 407, 197);
  Line(407, 120, 634, 120);
  Line(407, 122, 634, 122);
  SetColor(7);
  OutTextXY(415, 30, 'Name  :');
  OutTextXY(415, 40, 'Life  :');
  OutTextXY(415, 50, 'XP.   :');
  OutTextXY(415, 60, 'Magic :');
  OutTextXY(415, 80, 'Weapon:');
  OutTextXY(415, 90, 'Armor :');
  SetColor(9);
  Rectangle(2, 1, 637, 198);
  Rectangle(3, 1, 636, 198);
  Line(4, 15, 635, 15);
  Line(404, 16, 404, 197);
  Line(405, 16, 405, 197);
  Line(406, 121, 635, 121);
  SetFillStyle(1, 7);
  FloodFill(10, 5, 1);
  SetColor(12);
  OutTextXY(276, 5, 'C O M B A T');
  SetColor(1);
  case Screen.Keys.AreaMode of
    WorldRegion, HeavenRegion:
      for Y := 0 to 9 do
        for X := 0 to 10 do
          PutImage(X * 36 + 6, Y * 18 + 17, ActorImages[6]^, 0);
    TownRegion:
      for Y := 0 to 9 do
        for X := 0 to 10 do
          PutImage(X * 36 + 6, Y * 18 + 17, TileImages[1]^, 0);
    DungeonRegion:
      for Y := 0 to 9 do
        for X := 0 to 10 do
          PutImage(X * 36 + 6, Y * 18 + 17, TileImages[8]^, 0);
  end;
  SetVisualPage(1);
end;

function AdjacentCharacter(var Entity: PMapCharacter): Boolean;
var
  DX, DY: ShortInt;
begin
  AdjacentCharacter := False;
  DX := - 1;
  DY := - 1;
  repeat
    if (Entity^.X = LocalX + DX) and (Entity^.Y = LocalY + DY) then
    begin
      AdjacentCharacter := True;
      DY := 2;
      DX := - 1;
    end;
    DX := DX + 1;
    if DX = 2 then
    begin
      DX := - 1;
      DY := DY + 1;
    end;
  until DY = 2;
end;

function CheckOutdoorContact(var Entity: PWanderingMonster): Boolean;
var
  DX, DY: ShortInt;
begin
  CheckOutdoorContact := False;
  DX := - 1;
  DY := - 1;
  repeat
    if (Entity^.X = Player.WorldX + DX) and (Entity^.Y = Player.WorldY + DY) then
    begin
      if Entity^.Kind = 3 then
      begin
        PrintLeft('A thief tried to pick your pocket...');
        DX := Random(100) + 1;
        if DX <= 20 - Player.Abilities.Dexterity div 2 then
        begin
          DX := Random(Player.Gold div 10) + 1;
          Player.Gold := Player.Gold - DX;
          UpdateStats(1);
        end;
        Entity^.State := 2;
      end
      else
        CheckOutdoorContact := True;
      DY := 2;
      DX := - 1;
    end;
    DX := DX + 1;
    if DX = 2 then
    begin
      DX := - 1;
      DY := DY + 1;
    end;
  until DY = 2;
end;

function AdjacentMonster(var Entity: PWanderingMonster): Boolean;
var
  DX, DY: ShortInt;
begin
  AdjacentMonster := False;
  DX := - 1;
  DY := - 1;
  repeat
    if (Entity^.X = LocalX + DX) and (Entity^.Y = LocalY + DY) then
    begin
      AdjacentMonster := True;
      DY := 2;
      DX := - 1;
    end;
    DX := DX + 1;
    if DX = 2 then
    begin
      DX := - 1;
      DY := DY + 1;
    end;
  until DY = 2;
end;

procedure MoveCombatImage(Kind, OldX, OldY, X, Y: Byte);
begin
  case Screen.Keys.AreaMode of
    WorldRegion, HeavenRegion:
      PutImage(OldX * 36 + 6, OldY * 18 + 17, ActorImages[6]^, 0);
    TownRegion:
      PutImage(OldX * 36 + 6, OldY * 18 + 17, TileImages[1]^, 0);
    DungeonRegion:
      PutImage(OldX * 36 + 6, OldY * 18 + 17, TileImages[8]^, 0);
  end;
  if (X > - 1) and (X < 11) and (Y > - 1) and (Y < 10) and (Kind < 100) then
    PutImage(X * 36 + 6, Y * 18 + 17, ItemImages[Kind]^, 0);
  if (Kind = 100) and (X > - 1) and (X < 11) and (Y > - 1) and (Y < 10) then
    PutImage(X * 36 + 6, Y * 18 + 17, PlayerImage^, 0);
end;

procedure DrawMonsterFrame(var Entity: TCombatant);
begin
  if Entity.Health > 0 then
    PutImage(Entity.X * 36 + 6, Entity.Y * 18 + 17, ItemImages[Entity.Kind + 13]^, 0);
end;

procedure DrawMonster(var Entity: TCombatant);
begin
  if Entity.Health > 0 then
    PutImage(Entity.X * 36 + 6, Entity.Y * 18 + 17, ItemImages[Entity.Kind]^, 0);
end;

procedure CollectTreasure(Kind, Weapon, Armor, Count: Byte);
var
  Name: TItemName;
  Gold: Byte;
  Key: Char;
  IndexOrError: Integer;
  Condition: ShortInt;
begin
  Gold := 0;
  case Kind of
    TreasureSmall:
      Gold := Random(35) + 5;
    TreasureMedium:
      Gold := Random(65) + 20;
    TreasureLarge:
      Gold := Random(130) + 50;
    TreasureVampyr:
      begin
        PrintRight('The Vampyr turns to gaseous', 6);
        PrintRight('form and returns to his', 6);
        PrintRight('tomb, defeated.', 6);
        Player.Equipment.Progress.Claims.VampyrDefeated := 1;
      end;
    TreasureTalisman:
      begin
        PrintRight('You discovered a talisman!', 6);
        Player.Equipment.Progress.Missions.TalismanFound := 1;
        Gold := Random(130) + 50
      end;
  end;
  SetColor(10);
  Str(Gold, Name);
  if Gold > 0 then
    PrintRight('You found ' + Name + ' gold pieces.', 6);
  if Player.Gold + Gold < 9999 then
    Player.Gold := Player.Gold + Gold
  else
    Player.Gold := 9999;
  if (Armor <= 40) and (Armor > 0) then
  begin
    DescribeArmor(Armor, Name, Kind);
    ArmorRating(Armor, Condition);
    Condition := Random(Condition div 2) + 10;
    PrintRight('You found several suits of', 6);
    PrintRight(Name + '. They''re in...', 6);
    PrintRating(0, Armor, Condition, 1);
    PrintRight('condition. Put one on?', 6);
    repeat
      Key := ReadKey
    until UpCase(Key) in ['Y', 'N'];
    if UpCase(Key) = 'Y' then
    begin
      PrintRight('You dropped your old armor', 6);
      PrintRight('and put on the new one.', 6);
      PrintRight('Nice fit!', 6);
      Player.Equipment.Armor := Armor;
      Player.ArmorCondition := Condition;
      DrawCombatStats;
    end
    else
      PrintRight('Ok, fine.', 6);
    PrintRight('', 6);
  end;
  if (Weapon <= 40) and (Weapon <> 0) then
  begin
    Str(Count, Name);
    PrintRight('You found ' + Name, 6);
    DescribeWeapon(Weapon, Name, Gold, Kind);
    WeaponRating(Weapon, Condition);
    Condition := Random(Condition div 2) + 10;
    PrintRight(Name + '(s). They are in...', 6);
    PrintRating(1, Weapon, Condition, 1);
    PrintRight('condition. Take some?', 6);
    repeat
      Key := ReadKey
    until UpCase(Key) in ['Y', 'N'];
    if UpCase(Key) = 'Y' then
    begin
      Kind := 0;
      for Gold := 1 to 5 do
        if Player.Inventory.Backpack[Gold] = 0 then
          Kind := Kind + 1;
      if Kind = 0 then
      begin
        PrintRight('Your backpack is full. Sorry!', 6);
        Exit
      end;
      Str(Kind, Name);
      PrintRight('Your backpack has ' + Name, 6);
      PrintRight('slots open.', 6);
      PrintRight('Take how many?', 6);
      Key := ReadKey;
      if Key = #0 then
        Key := ReadKey;
      if not (Key in ['2'..'5']) then
        Key := '1';
      Val(Key, Kind, IndexOrError);
      if Kind > Count then
      begin
        PrintRight('There aren''t that many!', 6);
        Str(Count, Name);
        PrintRight('You get ' + Name + ', and that''s it.', 6);
        Kind := Count
      end;
      Gold := 0;
      for IndexOrError := 1 to 5 do
        if (Player.Inventory.Backpack[IndexOrError] = 0) and (Gold < Kind) then
        begin
          Player.Inventory.Backpack[IndexOrError] := Weapon;
          Player.Condition.SignedValues[IndexOrError] := Condition;
          Gold := Gold + 1
        end;
      PrintRight('You''ve got it.', 6);
    end
    else
      PrintRight('Ok, fine.', 6);
    PrintRight('', 6);
  end;
  Delay(500);
end;

procedure VampyrBite;
begin
  if Random(100) < 80 then
  begin
    PrintRight('Vampyr bit you...', 2);
    PrintRight('You died instantly!!!', 2);
    Player.Health := 0;
    DrawCombatStats
  end
  else
  begin
    PrintRight('Vampyr tried to', 2);
    PrintRight('bite you but missed!', 2)
  end;
end;

procedure MonsterAttack(Kind: Byte);
var
  Damage, Armor, Bonus: Byte;
  DexterityModifier: ShortInt;
  HitChance: Real;
  Name: TItemName;
begin
  if (Screen.Keys.AreaMode = DungeonRegion) and (Kind = 12) and (Player.WorldX = 98)
    and (Player.WorldY in [93, 94]) and (Random(100) < 41) then
  begin
    if Player.Equipment.Progress.Special.BlueRose <> 0 then
    begin
      PrintRight('Vampyr tried to bite', 2);
      PrintRight('you but the sight of', 2);
      PrintRight('the blue rose stopped', 2);
      PrintRight('him.', 2)
    end
    else
      VampyrBite;
  end
  else
  begin
    PrintRight(EnemyTemplates[Kind].Name, 5);
    PrintRight('armed with', 2);
    DescribeArmor(Player.Equipment.Armor, Name, Armor);
    DescribeWeapon(EnemyTemplates[Kind].Weapon, Name, Damage, Bonus);
    PrintRight(Name + ' attacking...', 2);
    DexterityModifier := 0;
    if Player.Abilities.Dexterity > 12 then
      DexterityModifier := (Player.Abilities.Dexterity - 12) * 2;
    if Player.Abilities.Dexterity < 6 then
      DexterityModifier := (Player.Abilities.Dexterity - 6) * 2;
    HitChance := EnemyTemplates[Kind].AttackSkill * 1.6 - Player.Abilities.Skills.Defense / 7 - Armor
      - DexterityModifier + Bonus * 3;
    Armor := Random(100) + 1;
    if Armor <= HitChance then
    begin
      Str(Damage, Name);
      PrintRight('Hits for ' + Name + ' pts of damage!', 2);
      if Player.ArmorCondition > 0 then
        WearArmor(Damage);
      if EnemyTemplates[Kind].Ability = AbilityRustArmor then
      begin
        Bonus := Random(100) + 1;
        if (Bonus < 31) and (Player.Equipment.Armor in [5..10, 15..20, 25..30, 35..40]) then
        begin
          PrintRight('Your armor starts rusting...', 2);
          Player.Equipment.Armor := 0;
          PrintRight('...and falls apart!!!', 2);
          DrawCombatStats
        end
      end;
      PrintRight('', 2);
      if Screen.Keys.SoundOn <> 0 then
        PunchSound;
      if Damage > Player.Health then
        Player.Health := 0
      else
        Player.Health := Player.Health - Damage;
      DrawCombatStats;
    end
    else
    begin
      PrintRight('Missed...', 2);
      PrintRight('', 2);
      if Screen.Keys.SoundOn <> 0 then
        MissSound
    end;
  end;
end;

procedure PlayerAttack(var Entity: TCombatant; ArmorKind: Byte);
var
  Damage, Armor, Bonus: Byte;
  StrengthModifier, DexterityModifier: ShortInt;
  HitChance: Real;
  Name: TItemName;
begin
  PrintRight(Player.Name, 4);
  PrintRight('armed with', 1);
  DescribeArmor(ArmorKind, Name, Armor);
  DescribeWeapon(Player.Abilities.Weapon, Name, Damage, Bonus);
  PrintRight(Name + ' attacking...', 1);
  StrengthModifier := 0;
  DexterityModifier := 0;
  if Player.Abilities.Strength > 10 then
    StrengthModifier := (Player.Abilities.Strength - 10) * 2;
  if Player.Abilities.Strength < 6 then
    StrengthModifier := (Player.Abilities.Strength - 6) * 2;
  if Player.Abilities.Dexterity > 12 then
    DexterityModifier := Player.Abilities.Dexterity - 12;
  if Player.Abilities.Dexterity < 4 then
    DexterityModifier := Player.Abilities.Dexterity - 4;
  HitChance := Player.Abilities.Skills.Attack * 1.5 + StrengthModifier + DexterityModifier + Bonus * 3
    - EnemyTemplates[Entity.Kind].ArmorRating - Armor;
  Armor := Random(100) + 1;
  if Armor <= HitChance then
  begin
    Str(Damage, Name);
    PrintRight('Hits for ' + Name + ' pts of damage!', 1);
    PrintRight('', 1);
    if Screen.Keys.SoundOn <> 0 then
      PunchSound;
    if Entity.Health < Damage then
      Entity.Health := 0
    else
      Entity.Health := Entity.Health - Damage;
    if Player.Condition.Equipped > 0 then
    begin
      WearWeapon(EnemyTemplates[Entity.Kind].ArmorRating);
      DrawCombatStats
    end;
  end
  else
  begin
    PrintRight('Missed...', 1);
    PrintRight('', 1);
    if Screen.Keys.SoundOn <> 0 then
      MissSound
  end;
end;

function ConfirmRetreat(var ResultCode: Byte): Boolean;
var
  Key: Char;
begin
  ConfirmRetreat := False;
  PrintRight('Do you want to run from', 1);
  PrintRight('the battle? [Y/N]', 1);
  PrintRight('', 1);
  repeat
    Key := ReadKey;
    if Key = #0 then
      Key := ReadKey
  until Key in ['Y', 'N', 'y', 'n'];
  if Key in ['Y', 'y'] then
  begin
    ConfirmRetreat := True;
    ResultCode := PlayerRetreated
  end;
end;

function FireMissile(Direction, X, Y: Byte; Entities: TCombatants; PlayerX, PlayerY, MissileKind: Byte): Byte;
{ Returns 0 for the player, 1..8 for a monster, or 9 for a missed shot. }

var
  EntityIndex, HitCode: Byte;
begin
  HitCode := 10;
  repeat
    case Direction of
      1:
        if Y > 0 then
          Y := Y - 1
        else
          Y := 200;
      2:
        Y := Y + 1;
      3:
        if X > 0 then
          X := X - 1
        else
          X := 200;
      4:
        X := X + 1;
    end;
    if (MissileKind <> 5) and (X < 11) and (Y < 10) and (X >= 0) and (Y >= 0) then
      PutImage(X * 36 + 6, Y * 18 + 17, ActorImages[MissileKind + 7]^, 0);
    if (MissileKind = 5) and (X < 11) and (Y < 10) and (X >= 0) and (Y >= 0) then
      PutImage(X * 36 + 6, Y * 18 + 17, ActorImages[14]^, 0);
    Delay(160);
    EntityIndex := 0;
    repeat
      EntityIndex := EntityIndex + 1;
      if (Entities[EntityIndex].X = X) and (Entities[EntityIndex].Y = Y) then
        EntityIndex := EntityIndex + 10
    until EntityIndex > 7;
    if (X = PlayerX) and (Y = PlayerY) then
    begin
      EntityIndex := 0;
      HitCode := 0
    end;
    if (EntityIndex > 10) and (X < 11) and (Y < 10) and (X >= 0) and (Y >= 0) then
      HitCode := EntityIndex - 10
    else
      if (X < 11) and (Y < 10) and (X >= 0) and (Y >= 0) then
        case Screen.Keys.AreaMode of
          WorldRegion, HeavenRegion:
            PutImage(X * 36 + 6, Y * 18 + 17, ActorImages[6]^, 0);
          TownRegion:
            PutImage(X * 36 + 6, Y * 18 + 17, TileImages[1]^, 0);
          DungeonRegion:
            PutImage(X * 36 + 6, Y * 18 + 17, TileImages[8]^, 0);
        end;
    if (X < 0) or (Y < 0) or (X > 10) or (Y > 9) then
      HitCode := 9;
  until HitCode < 10;
  FireMissile := HitCode;
end;

procedure ApplySpellDamage(var Health: Integer; SpellKind, DamageDivisor: Byte);
var
  Damage: Byte;
  DamageText: string[2];
begin
  case SpellKind of
    0:
      begin
        Damage := (Random(7) + 6) div DamageDivisor;
        if Damage <= Health then
          Health := Health - Damage
        else
          Health := 0;
        PrintRight('Magic Missiles hits doing...', 3);
        Str(Damage, DamageText);
        PrintRight(DamageText + ' points of damage!!!', 3)
      end;
    1:
      begin
        Damage := (Random(10) + 24) div DamageDivisor;
        if Damage <= Health then
          Health := Health - Damage
        else
          Health := 0;
        PrintRight('Fireball hits doing...', 3);
        Str(Damage, DamageText);
        PrintRight(DamageText + ' points of damage!!!', 3)
      end;
    2:
      begin
        Damage := (Random(11) + 14) div DamageDivisor;
        if Damage <= Health then
          Health := Health - Damage
        else
          Health := 0;
        PrintRight('Lightning hits doing...', 3);
        Str(Damage, DamageText);
        PrintRight(DamageText + ' points of damage!!!', 3)
      end;
    3:
      begin
        Damage := (Random(4) + 4) div DamageDivisor;
        if Damage <= Health then
          Health := Health - Damage
        else
          Health := 0;
        PrintRight('Burning hands burned for...', 3);
        Str(Damage, DamageText);
        PrintRight(DamageText + ' points of damage!!!', 3)
      end;
  end;
  PrintRight('', 3);
end;

procedure ResetStatusEffects;
begin
  Player.Inventory.EffectTurns := 0;
  case Player.Effect of
    MysticalBoost:
      Player.Abilities.Skills.OffensiveMagic := Player.Abilities.BaseSkills.OffensiveMagic;
    Heroism:
      Player.Abilities.Skills.Attack := Player.Abilities.BaseSkills.Attack;
    SpellProtection:
      Player.Abilities.Skills.DefensiveMagic := Player.Abilities.BaseSkills.DefensiveMagic;
    Shield, IronSkin:
      Player.Abilities.Skills.Defense := Player.Abilities.BaseSkills.Defense;
    Confusion:
      begin
        PrintRight('Confusion wore off...', 3);
        PrintRight('', 3)
      end;
    TimeDelay:
      begin
        PrintRight('Time continues...', 3);
        PrintRight('', 3)
      end;
  end;
  Player.Effect := NoEffect;
end;

procedure MonsterDies;
begin
  PrintRight('Monster dies!!!', 3);
end;

procedure CastCombatSpell(X, Y: Byte; var Entities: TCombatants; var State, Armor: Byte);
var
  Key: Char;
  B, N, D: Byte;
  TargetHealth: Integer;
  CastChance: Real;
begin
  PrintRight('Spells:', 3);
  PrintRight('(A) Magic Missiles', 3);
  PrintRight('(B) Fireball', 3);
  PrintRight('(C) Lightning', 3);
  PrintRight('(D) Burning Hands', 3);
  PrintRight('(E) Enemy Disintegration', 3);
  PrintRight('(F) Spell Protection', 3);
  PrintRight('<ANY KEY> TO CONTINUE...', 2);
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  PrintRight('(G) Shield', 3);
  PrintRight('(H) Confusion', 3);
  PrintRight('(I) Time Delay', 3);
  PrintRight('(J) Iron Skin', 3);
  PrintRight('(K) Scare', 3);
  if Player.Equipment.Progress.Special.RustArmor <> 0 then
    PrintRight('(L) Rust Armor', 3)
  else
    PrintRight('', 3);
  PrintRight('Which one?', 3);
  Key := ReadKey;
  if Key = #0 then
  begin
    Key := ReadKey;
    Key := 'X';
  end;
  B := 0;
  case UpCase(Key) of
    'A':
      B := 6;
    'B':
      B := 12;
    'C':
      B := 13;
    'D':
      B := 3;
    'E':
      B := 16;
    'F':
      B := 4;
    'G':
      B := 6;
    'H':
      B := 8;
    'I':
      B := 15;
    'J':
      B := 10;
    'K':
      B := 3;
    'L':
      if Player.Equipment.Progress.Special.RustArmor <> 0 then
        B := 20;
  end;
  if not (UpCase(Key) in ['A'..'L']) then
    Key := 'X';
  if (B > 0) and (Player.Mana < B) then
  begin
    Key := 'W';
    PrintRight('Not enough Magic.', 3);
  end;
  if (B > 0) and (Player.Mana >= B) then
    Player.Mana := Player.Mana - B;
  if UpCase(Key) = 'Z' then
    Key := 'Y';
  if (UpCase(Key) = 'L') and (Player.Equipment.Progress.Special.RustArmor = 0) then
    Key := 'X';
  if UpCase(Key) in ['F'..'K'] then
  begin
    CastChance := (Player.Abilities.Skills.DefensiveMagic * 1.4 + 50)
      - EnemyTemplates[Entities[1].Kind].AttackSkill;
    if Random(100) + 1 > CastChance then
      Key := 'Z';
  end;
  if UpCase(Key) in ['A'..'L'] then
  begin
    SetPalette(0, 22);
    if Screen.Keys.SoundOn <> 0 then
    begin
      MagicSound;
      MagicSound2;
      MagicSound3;
    end
    else
      Delay(40);
    SetPalette(0, 0);
    if (Player.Effect = Confusion) and (State in [21, 22]) then
      State := State - 20;
    if (Player.Effect = Confusion) and (State in [31, 32]) then
      State := State - 30;
    if (Player.Effect = Confusion) and (State in [41, 42]) then
      State := State - 40;
    ResetStatusEffects;
  end;
  case UpCase(Key) of
    'A', 'B':
      begin
        Player.Effect := NoEffect;
        case UpCase(Key) of
          'A':
            B := 5;
          'B':
            B := 1;
        end;
        PrintRight('Which direction?', 3);
        N := 0;
        Key := ReadKey;
        if Key = #0 then
          Key := ReadKey
        else
          Key := 'Z';
        case UpCase(Key) of
          'K':
            N := FireMissile(3, X, Y, Entities, X, Y, B);
          'M':
            N := FireMissile(4, X, Y, Entities, X, Y, B);
          'H':
            N := FireMissile(1, X, Y, Entities, X, Y, B);
          'P':
            N := FireMissile(2, X, Y, Entities, X, Y, B);
          'Z':
            PrintRight('Cursor keys only!', 3);
        end;
        if N = 0 then
          PrintRight('Missed...', 3);
        if (N > 0) and (N < 9) then
        begin
          if (Player.Abilities.Skills.OffensiveMagic * 1.2 + 50)
            - EnemyTemplates[Entities[N].Kind].MagicResistance >= Random(100) + 1 then
          begin
            case B of
              5:
                B := 0;
              1:
                B := 1;
            end;
            TargetHealth := Entities[N].Health;
            ApplySpellDamage(TargetHealth, B, 1);
            Entities[N].Health := TargetHealth;
            if Entities[N].Health < 1 then
            begin
              MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, 200, 200);
              MonsterDies;
              PrintRight('', 3);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[N].Kind].Experience;
              DrawCombatStats;
            end
            else
            begin
              MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, Entities[N].X, Entities[N].Y);
            end;
          end
          else
          begin
            PrintRight('Monster resisted..', 3);
            case B of
              5:
                B := 0;
              1:
                B := 1;
            end;
            TargetHealth := Entities[N].Health;
            ApplySpellDamage(TargetHealth, B, 4);
            Entities[N].Health := TargetHealth;
            if Entities[N].Health < 1 then
            begin
              MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, 200, 200);
              MonsterDies;
              PrintRight('', 3);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[N].Kind].Experience;
              DrawCombatStats;
            end
            else
            begin
              MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, Entities[N].X, Entities[N].Y);
            end;
          end;
        end;
      end;
    'C':
      begin
        Player.Effect := NoEffect;
        PrintRight('Which direction?', 3);
        Key := ReadKey;
        B := X;
        D := Y;
        N := 0;
        if Key = #0 then
          Key := ReadKey
        else
          Key := 'Z';
        repeat
          case UpCase(Key) of
            'K':
              N := FireMissile(3, B, D, Entities, X, Y, 3);
            'M':
              N := FireMissile(4, B, D, Entities, X, Y, 3);
            'H':
              N := FireMissile(1, B, D, Entities, X, Y, 3);
            'P':
              N := FireMissile(2, B, D, Entities, X, Y, 3);
            'Z':
              PrintRight('Cursor keys only!', 3);
          end;
          if N = 0 then
            PrintRight('Missed...', 3);
          if (N > 0) and (N < 9) then
          begin
            B := Entities[N].X;
            D := Entities[N].Y;
            if (Player.Abilities.Skills.OffensiveMagic * 1.2 + 50)
              - EnemyTemplates[Entities[N].Kind].MagicResistance >= Random(100) + 1 then
            begin
              TargetHealth := Entities[N].Health;
              ApplySpellDamage(TargetHealth, 2, 1);
              Entities[N].Health := TargetHealth;
              if Entities[N].Health < 1 then
              begin
                MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, 200, 200);
                MonsterDies;
                PrintRight('', 3);
                Player.Experience := Player.Experience + EnemyTemplates[Entities[N].Kind].Experience;
                DrawCombatStats;
              end
              else
              begin
                MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, Entities[N].X, Entities[N].Y);
              end;
            end
            else
            begin
              PrintRight('Monster Resisted..', 3);
              TargetHealth := Entities[N].Health;
              ApplySpellDamage(TargetHealth, 2, 4);
              Entities[N].Health := TargetHealth;
              if Entities[N].Health < 1 then
              begin
                MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, 200, 200);
                MonsterDies;
                PrintRight('', 3);
                Player.Experience := Player.Experience + EnemyTemplates[Entities[N].Kind].Experience;
                DrawCombatStats;
              end
              else
              begin
                MoveCombatImage(Entities[N].Kind, Entities[N].X, Entities[N].Y, Entities[N].X, Entities[N].Y);
              end;
            end;
          end;
        until (N = 9) or (N = 0);
      end;
    'D':
      begin
        Player.Effect := NoEffect;
        PrintRight('Which direction?', 3);
        Key := ReadKey;
        B := X;
        N := Y;
        if Key = #0 then
          Key := ReadKey
        else
          Key := 'Z';
        case UpCase(Key) of
          'K':
            B := B - 1;
          'M':
            B := B + 1;
          'H':
            N := N - 1;
          'P':
            N := N + 1;
          'Z':
            PrintRight('Cursor keys only!', 3);
        end;
        for D := 1 to 8 do
          if (Entities[D].X = B) and (Entities[D].Y = N) then
          begin
            if (Player.Abilities.Skills.OffensiveMagic * 1.2 + 50)
              - EnemyTemplates[Entities[N].Kind].MagicResistance >= Random(100) + 1 then
            begin
              TargetHealth := Entities[D].Health;
              ApplySpellDamage(TargetHealth, 3, 1);
              Entities[D].Health := TargetHealth;
              if Entities[D].Health < 1 then
              begin
                MoveCombatImage(Entities[D].Kind, Entities[D].X, Entities[D].Y, 200, 200);
                MonsterDies;
                PrintRight('', 3);
                Player.Experience := Player.Experience + EnemyTemplates[Entities[D].Kind].Experience;
                DrawCombatStats;
              end;
            end
            else
            begin
              PrintRight('Monster resisted...', 3);
              TargetHealth := Entities[D].Health;
              ApplySpellDamage(TargetHealth, 3, 4);
              Entities[D].Health := TargetHealth;
              if Entities[D].Health < 1 then
              begin
                MoveCombatImage(Entities[D].Kind, Entities[D].X, Entities[D].Y, 200, 200);
                MonsterDies;
                PrintRight('', 3);
                Player.Experience := Player.Experience + EnemyTemplates[Entities[D].Kind].Experience;
                DrawCombatStats;
              end;
            end;
          end;
      end;
    'E':
      begin
        Player.Effect := NoEffect;
        PrintRight('Enemy Disintegration', 3);
        PrintRight('', 3);
        D := Player.Level * 2 + 98;
        B := 1;
        N := 0;
        repeat
          if (Entities[B].Health <= D) and (Entities[B].Health > 0) then
          begin
            if (Player.Abilities.Skills.OffensiveMagic * 1.2 + 50)
              - EnemyTemplates[Entities[B].Kind].MagicResistance >= Random(100) + 1 then
            begin
              D := D - Entities[B].Health;
              Entities[B].Health := 0;
              MoveCombatImage(Entities[B].Kind, Entities[B].X, Entities[B].Y, 200, 200);
              Entities[B].X := 200;
              Entities[B].Y := 200;
              if Screen.Keys.SoundOn <> 0 then
                PunchSound;
              MonsterDies;
              PrintRight('', 3);
              N := N + 1;
              Player.Experience := Player.Experience + EnemyTemplates[Entities[B].Kind].Experience div 2;
              DrawCombatStats;
            end
            else
              PrintRight('Monster resisted...', 3);
          end;
          B := B + 1;
        until (B = 9) or (D < 1);
        if N = 0 then
        begin
          PrintRight('Failed...', 3);
          MissSound;
        end;
        PrintRight('', 3);
      end;
    'F':
      begin
        Player.Effect := SpellProtection;
        B := Random(5) + 11;
        if Player.Abilities.Skills.DefensiveMagic + B <= 100 then
          Player.Abilities.Skills.DefensiveMagic := Player.Abilities.Skills.DefensiveMagic + B
        else
          Player.Abilities.Skills.DefensiveMagic := 100;
        Player.Inventory.EffectTurns := 20;
        PrintRight('Spell protection', 3);
        PrintRight('has been cast.', 3);
        PrintRight('', 3);
      end;
    'G':
      begin
        Player.Effect := Shield;
        B := Random(5) + 11;
        if Player.Abilities.Skills.Defense + B <= 100 then
          Player.Abilities.Skills.Defense := Player.Abilities.Skills.Defense + B
        else
          Player.Abilities.Skills.Defense := 100;
        Player.Inventory.EffectTurns := 20;
        PrintRight('Shield has been cast.', 3);
        PrintRight('', 3);
      end;
    'H':
      begin
        Player.Effect := Confusion;
        PrintRight('Confusion has been cast.', 3);
        PrintRight('', 3);
        Player.Inventory.EffectTurns := 85;
      end;
    'I':
      begin
        Player.Effect := TimeDelay;
        PrintRight('Time Delay has been cast.', 3);
        PrintRight('', 3);
        Player.Inventory.EffectTurns := 92;
      end;
    'J':
      begin
        Player.Effect := IronSkin;
        B := Random(6) + 30;
        if Player.Abilities.Skills.Defense + B <= 100 then
          Player.Abilities.Skills.Defense := Player.Abilities.Skills.Defense + B
        else
          Player.Abilities.Skills.Defense := 100;
        PrintRight('Iron Skin has been cast.', 3);
        PrintRight('', 3);
        Player.Inventory.EffectTurns := 60;
      end;
    'K':
      begin
        PrintRight('Scare has been cast.', 3);
        N := 0;
        for B := 1 to 8 do
          N := N + Entities[B].Health;
        if Player.Health / 1.5 >= N then
        begin
          State := 2;
          PrintRight('Monsters are scared!!', 3);
        end
        else
        begin
          PrintRight('Failed...', 3);
          MissSound;
        end;
        PrintRight('', 3);
      end;
    'L':
      begin
        if Armor in [5..10, 15..20, 25..30, 35..40] then
        begin
          Armor := 0;
          PrintRight('Monsters'' Armors are gone.', 3);
        end
        else
        begin
          PrintRight('Monsters are not wearing', 3);
          PrintRight('metal armors.', 3);
        end;
      end;
    'X':
      PrintRight('Please use the correct keys.', 3);
    'Z':
      begin
        PrintRight('Your concentration is broken', 3);
        PrintRight('by the monsters'' movements.', 3);
      end;
  end;
  DrawCombatStats;
  PrintRight('', 3);
end;

procedure SwapWeapon;
var
  Key: Char;
  SlotOrTemp, Rating, Bonus: Byte;
  Name: TItemName;
  SlotText: string[1];
begin
  PrintRight('Backpack contains:', 1);
  for SlotOrTemp := 1 to 5 do
  begin
    DescribeWeapon(Player.Inventory.Backpack[SlotOrTemp], Name, Rating, Bonus);
    Str(SlotOrTemp, SlotText);
    if Player.Inventory.Backpack[SlotOrTemp] = 0 then
      Name := 'Nothing';
    PrintRight(SlotText + '> ' + Name, 1);
  end;
  PrintRight('Swap with what?', 1);
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    '1':
      begin
        SlotOrTemp := Player.Abilities.Weapon;
        Player.Abilities.Weapon := Player.Inventory.Backpack[1];
        Player.Inventory.Backpack[1] := SlotOrTemp;
        SlotOrTemp := Player.Condition.Equipped;
        Player.Condition.Equipped := Player.Condition.Pack[1];
        Player.Condition.Pack[1] := SlotOrTemp;
      end;
    '2':
      begin
        SlotOrTemp := Player.Abilities.Weapon;
        Player.Abilities.Weapon := Player.Inventory.Backpack[2];
        Player.Inventory.Backpack[2] := SlotOrTemp;
        SlotOrTemp := Player.Condition.Equipped;
        Player.Condition.Equipped := Player.Condition.Pack[2];
        Player.Condition.Pack[2] := SlotOrTemp;
      end;
    '3':
      begin
        SlotOrTemp := Player.Abilities.Weapon;
        Player.Abilities.Weapon := Player.Inventory.Backpack[3];
        Player.Inventory.Backpack[3] := SlotOrTemp;
        SlotOrTemp := Player.Condition.Equipped;
        Player.Condition.Equipped := Player.Condition.Pack[3];
        Player.Condition.Pack[3] := SlotOrTemp;
      end;
    '4':
      begin
        SlotOrTemp := Player.Abilities.Weapon;
        Player.Abilities.Weapon := Player.Inventory.Backpack[4];
        Player.Inventory.Backpack[4] := SlotOrTemp;
        SlotOrTemp := Player.Condition.Equipped;
        Player.Condition.Equipped := Player.Condition.Pack[4];
        Player.Condition.Pack[4] := SlotOrTemp;
      end;
    '5':
      begin
        SlotOrTemp := Player.Abilities.Weapon;
        Player.Abilities.Weapon := Player.Inventory.Backpack[5];
        Player.Inventory.Backpack[5] := SlotOrTemp;
        SlotOrTemp := Player.Condition.Equipped;
        Player.Condition.Equipped := Player.Condition.Pack[5];
        Player.Condition.Pack[5] := SlotOrTemp;
      end;
  end;
  if Key in ['1'..'5'] then
    PrintRight('Swapped.', 1);
  PrintRight('', 1);
  DrawCombatStats;
end;

function ResolveCombat(var Kind, State, MonsterCount: Byte): Byte;
label
  1, 2;

var
  Key: Char;
  Entities: TCombatants;
  PlayerX, PlayerY, MonsterArmor, I, J, K, Outcome, InitialMonsterCount: Byte;
  SquareFree, MonsterActed: Boolean;
begin
  InitialMonsterCount := MonsterCount;
  if not (State in [1, 2]) then
    State := 1;
  RightMessageLine := 1;
  MonsterActed := False;
  MonsterArmor := EnemyTemplates[Kind].Armor;
  if Player.Health > 15 then
    PrintLeft('Combat!!!')
  else
    PrintLeft('Uh-oh... looks like you are in trouble...');
  BuildCombatScreen;
  DrawCombatStats;
  for I := 1 to 8 do
    Entities[I].Health := 0;
  for I := 1 to MonsterCount do
  begin
    Entities[I].Health := EnemyTemplates[Kind].Health.Low;
    Entities[I].Kind := Kind;
    case I of
      1:
        begin
          Entities[I].X := 5;
          Entities[I].Y := 4;
        end;
      2:
        begin
          Entities[I].X := 4;
          Entities[I].Y := 3;
        end;
      3:
        begin
          Entities[I].X := 6;
          Entities[I].Y := 3;
        end;
      4:
        begin
          Entities[I].X := 3;
          Entities[I].Y := 2;
        end;
      5:
        begin
          Entities[I].X := 5;
          Entities[I].Y := 2;
        end;
      6:
        begin
          Entities[I].X := 7;
          Entities[I].Y := 2;
        end;
      7:
        begin
          Entities[I].X := 4;
          Entities[I].Y := 1;
        end;
      8:
        begin
          Entities[I].X := 6;
          Entities[I].Y := 1;
        end;
    end;
    MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y);
  end;
  PlayerX := 5;
  PlayerY := 7;
  MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY);
  Outcome := CombatContinues;
  FlushKeyboard;
  I := Random(2);
  if (I = 1) and (Screen.Keys.SoundOn <> 0) then
    BattleCrySound;
  if (I = 0) and (Screen.Keys.SoundOn <> 0) then
    BattleCrySound2;
  1:
  repeat
    for J := 1 to 8 do
    begin
      if Player.Effect <> TimeDelay then
        DrawMonsterFrame(Entities[J]);
      Delay(60);
      if Player.Effect <> TimeDelay then
        DrawMonster(Entities[J]);
      Delay(5);
    end;
  until KeyPressed;
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case UpCase(Key) of
    'M':
      begin
        if PlayerX + 1 > 10 then
        begin
          if ConfirmRetreat(Outcome) then
            goto 2;
        end
        else
        begin
          SquareFree := True;
          I := 0;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = PlayerY) and (Entities[J].X = PlayerX + 1) and (Entities[J].Health > 0) then
              I := J;
          if I = 0 then
          begin
            MoveCombatImage(100, PlayerX, PlayerY, PlayerX + 1, PlayerY);
            PlayerX := PlayerX + 1;
          end;
          if (I > 0) and (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
            PrintRight('You must FIRE that weapon!!', 1);
          if (I > 0) and not (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
          begin
            PlayerAttack(Entities[I], MonsterArmor);
            if Entities[I].Health < 1 then
            begin
              MonsterDies;
              PrintRight('', 1);
              MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[I].Kind].Experience;
              Entities[I].X := 200;
              Entities[I].Y := 200;
              DrawCombatStats;
            end;
          end;
        end;
      end;
    'K':
      begin
        if PlayerX - 1 < 0 then
        begin
          if ConfirmRetreat(Outcome) then
            goto 2;
        end
        else
        begin
          I := 0;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = PlayerY) and (Entities[J].X = PlayerX - 1) and (Entities[J].Health > 0) then
              I := J;
          if I = 0 then
          begin
            MoveCombatImage(100, PlayerX, PlayerY, PlayerX - 1, PlayerY);
            PlayerX := PlayerX - 1;
          end;
          if (I > 0) and (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
            PrintRight('You must FIRE that weapon!!', 1);
          if (I > 0) and not (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
          begin
            PlayerAttack(Entities[I], MonsterArmor);
            if Entities[I].Health < 1 then
            begin
              MonsterDies;
              PrintRight('', 1);
              MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[I].Kind].Experience;
              Entities[I].X := 200;
              Entities[I].Y := 200;
              DrawCombatStats;
            end;
          end;
        end;
      end;
    'H':
      begin
        if PlayerY - 1 < 0 then
        begin
          if ConfirmRetreat(Outcome) then
            goto 2;
        end
        else
        begin
          I := 0;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = PlayerY - 1) and (Entities[J].X = PlayerX) and (Entities[J].Health > 0) then
              I := J;
          if I = 0 then
          begin
            MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY - 1);
            PlayerY := PlayerY - 1;
          end;
          if (I > 0) and (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
            PrintRight('You must FIRE that weapon!!', 1);
          if (I > 0) and not (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
          begin
            PlayerAttack(Entities[I], MonsterArmor);
            if Entities[I].Health < 1 then
            begin
              MonsterDies;
              PrintRight('', 1);
              MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[I].Kind].Experience;
              Entities[I].X := 200;
              Entities[I].Y := 200;
              DrawCombatStats;
            end;
          end;
        end;
      end;
    'P':
      begin
        if PlayerY + 1 > 9 then
        begin
          if ConfirmRetreat(Outcome) then
            goto 2;
        end
        else
        begin
          I := 0;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = PlayerY + 1) and (Entities[J].X = PlayerX) and (Entities[J].Health > 0) then
              I := J;
          if I = 0 then
          begin
            MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY + 1);
            PlayerY := PlayerY + 1;
          end;
          if (I > 0) and (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
            PrintRight('You must FIRE that weapon!!', 1);
          if (I > 0) and not (Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) then
          begin
            PlayerAttack(Entities[I], MonsterArmor);
            if Entities[I].Health < 1 then
            begin
              MonsterDies;
              PrintRight('', 1);
              MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[I].Kind].Experience;
              Entities[I].X := 200;
              Entities[I].Y := 200;
              DrawCombatStats;
            end;
          end;
        end;
      end;
    #3:
      begin
        GetImage(412, 126, 633, 188, MessageScroll^);
        PutImage(412, 126, MessageScroll^, 1);
        RightMessageLine := 1;
        goto 1;
      end;
    #13:
      begin
        PrintRight('Pass.', 1);
        PrintRight('', 1);
      end;
    'F':
      begin
        if Player.Abilities.Weapon in [8, 9, 18, 19, 28, 29, 38, 39] then
        begin
          if Player.Abilities.Weapon in [8, 18, 28, 38] then
            J := 2
          else
            J := 4;
          PrintRight('Which direction ?', 1);
          Key := ReadKey;
          if Key = #0 then
            Key := ReadKey
          else
            Key := 'Z';
          case UpCase(Key) of
            'K':
              I := FireMissile(3, PlayerX, PlayerY, Entities, PlayerX, PlayerY, J);
            'M':
              I := FireMissile(4, PlayerX, PlayerY, Entities, PlayerX, PlayerY, J);
            'H':
              I := FireMissile(1, PlayerX, PlayerY, Entities, PlayerX, PlayerY, J);
            'P':
              I := FireMissile(2, PlayerX, PlayerY, Entities, PlayerX, PlayerY, J);
            'Z':
              PrintRight('Cursor keys only.', 1);
          end;
          if (I > 0) and (I < 9) then
          begin
            PlayerAttack(Entities[I], MonsterArmor);
            if Entities[I].Health < 1 then
            begin
              MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
              Entities[I].X := 200;
              Entities[I].Y := 200;
              MonsterDies;
              PrintRight('', 1);
              Player.Experience := Player.Experience + EnemyTemplates[Entities[I].Kind].Experience;
              DrawCombatStats;
            end;
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y);
          end;
          if I = 9 then
            PrintRight('Missed...', 1);
        end
        else
          PrintRight('Use a missile weapon!', 1);
      end;
    'C':
      CastCombatSpell(PlayerX, PlayerY, Entities, State, MonsterArmor);
    'S':
      SwapWeapon;
    else
      goto 1;
  end;
  for I := 1 to MonsterCount do
    if (Entities[I].Health > 0) and (Player.Effect <> TimeDelay) and ((Entities[I].X < 10) or (Entities[I].Y
      < 9)) then
    begin
      MonsterActed := False;
      if State in [2, 21, 22] then
      begin
        if Entities[I].X > PlayerX then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].X = Entities[I].X + 1) and (Entities[J].Y = Entities[I].Y) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and (Entities[I].X = 10) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
            Entities[I].X := 200;
            Entities[I].Y := 200;
            SquareFree := False;
          end;
          if SquareFree then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X + 1, Entities[I].Y);
            Entities[I].X := Entities[I].X + 1;
            MonsterActed := True;
          end;
          if (Entities[I].X > 10) or (Entities[I].Y > 9) then
          begin
            Entities[I].X := 200;
            Entities[I].Y := 200;
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y);
          end;
        end;
        if (Entities[I].X < PlayerX) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].X = Entities[I].X - 1) and (Entities[J].Y = Entities[I].Y) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and (Entities[I].X = 0) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
            Entities[I].X := 200;
            Entities[I].Y := 200;
            SquareFree := False;
          end;
          if SquareFree then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X - 1, Entities[I].Y);
            Entities[I].X := Entities[I].X - 1;
            MonsterActed := True;
          end;
          if (Entities[I].X > 10) or (Entities[I].Y > 9) then
          begin
            Entities[I].X := 200;
            Entities[I].Y := 200;
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y);
          end;
        end;
        if (Entities[I].Y > PlayerY) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = Entities[I].Y + 1) and (Entities[J].X = Entities[I].X) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and (Entities[I].Y = 9) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
            Entities[I].X := 200;
            Entities[I].Y := 200;
            SquareFree := False;
          end;
          if SquareFree then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y + 1);
            Entities[I].Y := Entities[I].Y + 1;
            MonsterActed := True;
          end;
          if (Entities[I].X > 10) or (Entities[I].Y > 9) then
          begin
            Entities[I].X := 200;
            Entities[I].Y := 200;
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y);
          end;
        end;
        if (Entities[I].Y < PlayerY) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = Entities[I].Y - 1) and (Entities[J].X = Entities[I].X) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and (Entities[I].Y = 0) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, 200, 200);
            Entities[I].X := 200;
            Entities[I].Y := 200;
            SquareFree := False;
          end;
          if SquareFree then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y - 1);
            Entities[I].Y := Entities[I].Y - 1;
            MonsterActed := True;
          end;
          if (Entities[I].X > 10) or (Entities[I].Y > 9) then
          begin
            Entities[I].X := 200;
            Entities[I].Y := 200;
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y);
          end;
        end;
      end;
      if State in [1, 31, 32] then
      begin
        if EnemyTemplates[Entities[I].Kind].Ability in [AbilityMagicMissiles, AbilityFireball] then
        begin
          J := Random(100) + 1;
          if (J < 33) and ((Entities[I].X = PlayerX) or (Entities[I].Y = PlayerY)) then
            MonsterActed := True;
          if MonsterActed then
          begin
            if EnemyTemplates[Entities[I].Kind].Ability = AbilityMagicMissiles then
              K := 5
            else
              K := 1;
            if Entities[I].X > PlayerX then
              J := FireMissile(3, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, K);
            if Entities[I].X < PlayerX then
              J := FireMissile(4, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, K);
            if Entities[I].Y > PlayerY then
              J := FireMissile(1, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, K);
            if Entities[I].Y < PlayerY then
              J := FireMissile(2, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, K);
            MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY);
            if J = 0 then
            begin
              J := Player.Abilities.Skills.DefensiveMagic - EnemyTemplates[Entities[I].Kind].AttackSkill + 10;
              if J >= Random(100) + 1 then
              begin
                ApplySpellDamage(Player.Health, EnemyTemplates[Entities[I].Kind].Ability - 1, 1);
                DrawCombatStats;
                MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY);
              end
              else
              begin
                if EnemyTemplates[Entities[I].Kind].Ability = AbilityFireball then
                  PrintRight('You resisted the fireball!', 3)
                else
                begin
                  PrintRight('You resisted the magic', 3);
                  PrintRight('missiles!', 3);
                end;
                ApplySpellDamage(Player.Health, EnemyTemplates[Entities[I].Kind].Ability - 1, 4);
                DrawCombatStats;
                MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY);
              end;
            end;
          end;
        end;
        if (EnemyTemplates[Entities[I].Kind].Weapon in [8, 9, 18, 19, 28, 29, 38, 39]) and (not MonsterActed)
          and (Random(100) + 1 < 55) and (Entities[I].X = PlayerX) and (Entities[I].Y = PlayerY) then
        begin
          MonsterActed := True;
          if EnemyTemplates[Entities[I].Kind].Weapon in [8, 18, 28, 38] then
            J := 2
          else
            J := 4;
          if Entities[I].X > PlayerX then
            K := FireMissile(3, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, J);
          if Entities[I].X < PlayerX then
            K := FireMissile(4, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, J);
          if Entities[I].Y > PlayerY then
            K := FireMissile(1, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, J);
          if Entities[I].Y < PlayerY then
            K := FireMissile(2, Entities[I].X, Entities[I].Y, Entities, PlayerX, PlayerY, J);
          if K = 9 then
            PrintRight('Missed...', 2);
          if K = 0 then
          begin
            MonsterAttack(Entities[I].Kind);
            DrawCombatStats;
            MoveCombatImage(100, PlayerX, PlayerY, PlayerX, PlayerY);
          end;
        end;
        if (Entities[I].Y < PlayerY) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = Entities[I].Y + 1) and (Entities[J].X = Entities[I].X) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and ((PlayerY <> Entities[I].Y + 1) or (Entities[I].X <> PlayerX)) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y + 1);
            Entities[I].Y := Entities[I].Y + 1;
            MonsterActed := True;
          end;
          if SquareFree and (PlayerY = Entities[I].Y + 1) and (Entities[I].X = PlayerX)
            and (not MonsterActed) then
          begin
            MonsterAttack(Entities[I].Kind);
            MonsterActed := True;
          end;
        end;
        if (Entities[I].Y > PlayerY) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].Y = Entities[I].Y - 1) and (Entities[J].X = Entities[I].X) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and ((PlayerY <> Entities[I].Y - 1) or (Entities[I].X <> PlayerX)) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X, Entities[I].Y - 1);
            Entities[I].Y := Entities[I].Y - 1;
            MonsterActed := True;
          end;
          if SquareFree and (PlayerY = Entities[I].Y - 1) and (Entities[I].X = PlayerX)
            and (not MonsterActed) then
          begin
            MonsterAttack(Entities[I].Kind);
            MonsterActed := True;
          end;
        end;
        if (Entities[I].X < PlayerX) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].X = Entities[I].X + 1) and (Entities[J].Y = Entities[I].Y) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and ((PlayerX <> Entities[I].X + 1) or (Entities[I].Y <> PlayerY)) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X + 1, Entities[I].Y);
            Entities[I].X := Entities[I].X + 1;
            MonsterActed := True;
          end;
          if SquareFree and (PlayerX = Entities[I].X + 1) and (Entities[I].Y = PlayerY)
            and (not MonsterActed) then
          begin
            MonsterAttack(Entities[I].Kind);
            MonsterActed := True;
          end;
        end;
        if (Entities[I].X > PlayerX) and (not MonsterActed) then
        begin
          SquareFree := True;
          for J := 1 to MonsterCount do
            if (Entities[J].X = Entities[I].X - 1) and (Entities[J].Y = Entities[I].Y) and (Entities[J].Health
              > 0) then
              SquareFree := False;
          if SquareFree and ((PlayerX <> Entities[I].X - 1) or (Entities[I].Y <> PlayerY)) then
          begin
            MoveCombatImage(Entities[I].Kind, Entities[I].X, Entities[I].Y, Entities[I].X - 1, Entities[I].Y);
            Entities[I].X := Entities[I].X - 1;
            MonsterActed := True;
          end;
          if SquareFree and (PlayerX = Entities[I].X - 1) and (Entities[I].Y = PlayerY)
            and (not MonsterActed) then
          begin
            MonsterAttack(Entities[I].Kind);
            MonsterActed := True;
          end;
        end;
      end;
    end;
  if (EnemyTemplates[Entities[1].Kind].Name = 'The Vampyr') and (Random(100) + 1 < 16) and (Entities[2].Health
    < 1) and (Entities[3].Health < 1) and (Entities[4].Health < 1) then
  begin
    I := Random(3) + 1;
    PrintRight('Vampyr summons', 2);
    PrintRight('evil clerics...', 2);
    MonsterCount := MonsterCount + I;
    for J := 1 to I do
    begin
      Entities[J + 1].Kind := 6;
      Entities[J + 1].Health := EnemyTemplates[6].Health.Low;
      Entities[J + 1].Y := 0;
    end;
    I := 2;
    for J := 1 to 7 do
      if (Entities[1].X <> J) or ((Entities[1].Y <> 1) and (PlayerX <> J)) or (PlayerY <> 1) then
      begin
        Entities[I].X := J;
        I := I + 1;
      end;
  end;
  if EnemyTemplates[Entities[1].Kind].Ability = AbilityRegeneration then
    for I := 1 to MonsterCount do
      if (EnemyTemplates[Entities[I].Kind].Ability = AbilityRegeneration) and (Random(100) + 1 < 66)
        and (Entities[I].Health > 0) and (Entities[I].Health
        < EnemyTemplates[Entities[I].Kind].Health.Value) then
        Entities[I].Health := Entities[I].Health + Random(2) + 1;
      { Confusion adds 20 for flight, 30 for attack, or 40 for no movement. }
  if Player.Effect = Confusion then
  begin
    if (Player.Effect = Confusion) and (State in [21, 22]) then
      State := State - 20;
    if (Player.Effect = Confusion) and (State in [31, 32]) then
      State := State - 30;
    if (Player.Effect = Confusion) and (State in [41, 42]) then
      State := State - 40;
    I := Random(100) + 1;
    if (I > 0) and (I < 41) then
      State := State + 20;
    if (I > 40) and (I < 51) then
      State := State + 40;
    if I > 50 then
      State := State + 30;
  end;
  Player.Inventory.EffectTurns := Player.Inventory.EffectTurns + 1;
  if Player.Inventory.EffectTurns > 100 then
  begin
    if (Player.Effect = Confusion) and (State in [21, 22]) then
      State := State - 20;
    if (Player.Effect = Confusion) and (State in [31, 32]) then
      State := State - 30;
    if (Player.Effect = Confusion) and (State in [41, 42]) then
      State := State - 40;
    ResetStatusEffects;
    DrawCombatStats;
  end;
  J := 0;
  for I := 1 to MonsterCount do
  begin
    if (Entities[I].Health < 1) and (State <> 2) then
      J := J + 1;
    if (State in [2, 21, 22]) and ((Entities[I].X > 10) or (Entities[I].Y > 9)) then
      J := J + 1;
  end;
  if J = MonsterCount then
  begin
    Outcome := CombatWon;
    PrintRight('', 1);
    PrintRight('Victory!!!!', 1);
    PrintRight('', 1);
    if Screen.Keys.SoundOn <> 0 then
      CongratsSound;
  end;
  if (J = MonsterCount) and (State in [2, 21, 22]) then
    Outcome := EnemyRetreated;
  if Player.Health < 1 then
  begin
    Outcome := CombatLost;
    PrintRight('', 2);
    PrintRight('Battle Lost...', 2);
    PrintRight('', 2);
  end;
  if Outcome >= CombatContinues then
    goto 1;
  2:
  FlushKeyboard;
  J := 0;
  if Player.Effect in [Confusion, TimeDelay] then
    ResetStatusEffects;
  for I := 1 to 8 do
    if Entities[I].Health > 0 then
      J := J + 1;
  MonsterCount := J;
  if (Screen.Keys.AreaMode = DungeonRegion) and (Entities[1].Kind = 12) and (Player.WorldX = 98)
    and (Player.WorldY in [93, 94]) then
    MonsterCount := 1;
  if (Screen.Keys.AreaMode = DungeonRegion) and (Entities[1].Kind = 12) and (Entities[1].Health <= 0)
    and (Player.WorldX = 98) and (Player.WorldY in [93, 94]) then
  begin
    MonsterCount := 0;
    Outcome := CombatWon;
  end;
  if (Outcome = EnemyRetreated) and (MonsterCount = 0) then
    Outcome := CombatWon;
  if Outcome = EnemyRetreated then
    State := 2;
  if Outcome = CombatWon then
    CollectTreasure(EnemyTemplates[Entities[1].Kind].TreasureClass, EnemyTemplates[Entities[1].Kind].Weapon,
      MonsterArmor, InitialMonsterCount);
  Delay(500);
  SetVisualPage(0);
  SetActivePage(0);
  UpdateStats(2);
  ResolveCombat := Outcome;
end;
end.
