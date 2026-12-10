program Vampyr;
{$S-,I-}
{$M 25000,0,655360}
uses Crt, Music, Graph, TextIO, BGIDRVR, Title, World, Combat, Monsters, GameIO, Shops, Globals;

label
  1;

type
  TMonsterType = Globals.TEnemyTemplate;
  TWanderingMonster = record
    Kind, State, MemberCount, X, Y, OldTile: Byte
  end;
  TMapCharacter = record
    Kind, State, MemberCount, X, Y: Byte;
    First, Second: string[70];
    OldTile: Byte
  end;
  TWorldMap = array[1..100, 1..100] of Byte;
  TSign = record
    X, Y: Byte;
    First, Second: string[70]
  end;
  TLocalMap = array[1..50, 1..50] of Byte;

var
  BreakCheck: Byte absolute Crt.CheckBreak;
  EOFCheck: Byte absolute Crt.CheckEOF;
  VideoDirect: Byte absolute Crt.DirectVideo;
  SnowCheck: Byte absolute Crt.CheckSnow;
  BlocksMovement: array[0..29] of Byte absolute Globals.BlocksMovement;
  EnemyTemplates: array[0..12] of TMonsterType absolute Globals.EnemyTemplates;
  ShortEntities: array[0..3] of ^TWanderingMonster absolute Globals.ShortEntities;
  Encounters: array[0..24] of ^TMapCharacter absolute Globals.Encounters;
  WorldMap: ^TWorldMap absolute Globals.WorldMap;
  LocalMap: ^TLocalMap absolute Globals.LocalMap;
  TileImages: array[0..19] of Pointer absolute Globals.TileImages;
  ActorImages: array[0..14] of Pointer absolute Globals.ActorImages;

function AvoidDetection: Boolean;
var
  Roll: Byte;
begin
  Roll := Random(100) + 1;
  if Roll <= Suspicion then
    AvoidDetection := False
  else
    AvoidDetection := True;
end;

function AttemptLockPicking: Boolean;
var
  Odds: Real;
  Roll: Byte;
  DexterityModifier, LuckModifier: ShortInt;
begin
  if AvoidDetection then
  begin
    DexterityModifier := 0;
    LuckModifier := 0;
    if Player.Abilities.Dexterity > 11 then
      DexterityModifier := (Player.Abilities.Dexterity - 11) * 2;
    if Player.Abilities.Dexterity < 6 then
      DexterityModifier := (Player.Abilities.Dexterity - 6) * 2;
    if Player.Abilities.Luck > 10 then
      LuckModifier := Player.Abilities.Luck - 10;
    if Player.Abilities.Luck < 5 then
      LuckModifier := Player.Abilities.Luck - 5;
    Odds := Player.Abilities.Skills.LockPicking / 1.5 + DexterityModifier + LuckModifier;
    Roll := Random(100) + 1;
    if Roll <= Odds then
    begin
      if Screen.Keys.SoundOn <> 0 then
        CongratsSound;
      PrintLeft('Success!');
      AttemptLockPicking := true;
    end;
    if Roll > Odds then
    begin
      if Suspicion < 100 then
        Suspicion := Suspicion + 4;
      PrintLeft('Failure.  Pretty sad.');
      AttemptLockPicking := false;
    end;
  end
  else
  begin
    if Screen.Keys.SoundOn <> 0 then
      SirenSound;
    PrintLeft('Someone spotted you in your evil act!  Better run!');
    AttemptLockPicking := false;
    AlertMonsters;
  end;
end;

procedure PickLock;
var
  X, Y, Unused: Byte;
  Key: Char;
begin
  X := LocalX;
  Y := LocalY;
  PrintLeft('Pick lock.  Which direction?');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    KeyRight:
      X := X + 1;
    KeyLeft:
      X := X - 1;
    KeyDown:
      Y := Y + 1;
    KeyUp:
      Y := Y - 1;
    else
      PrintLeft('Consult your DOS manual about the use of cursor keys.');
  end;
  case Screen.Keys.AreaMode of
    TownRegion:
      case LocalMap^[X, Y] of
        14:
          PrintLeft('It''s not locked, fool!');
        25:
          if AttemptLockPicking then
          begin
            LocalMap^[X, Y] := 14;
            DrawTerrain(LocalX, LocalY);
          end;
          else
            PrintLeft('No doors there!');
      end;
    HeavenRegion:
      case LocalMap^[X, Y] of
        16:
          PrintLeft('It''s not locked, fool!');
        17:
          if AttemptLockPicking then
          begin
            LocalMap^[X, Y] := 16;
            DrawTerrain(LocalX, LocalY);
          end;
          else
            PrintLeft('No doors there!');
      end;
    else
      PrintLeft('Whatever you''re unlocking, it''s opened.');
  end;
end;

procedure CastMiscSpell;
var
  Roll, MagicCost: Byte;
  Key: Char;
  MentalModifier: ShortInt;
  Odds: Real;
begin
  PrintLeft('Misc. magic spells:');
  PrintLeft('1) Wizard Eye  2) Mystical Boost  3) Heroism');
  PrintLeft('4) Cure Light Wounds  5) Cure Critical Wounds');
  if Screen.Keys.AreaMode = DungeonRegion then
    PrintLeft('6) Exit To Land');
  PrintLeft('Cast which one? (0 to abort) ');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  if Key = '0' then
  begin
    PrintLeft('Ok...');
    Exit
  end;
  case Key of
    '1':
      MagicCost := 7;
    '2':
      MagicCost := 12;
    '3':
      MagicCost := 10;
    '4':
      MagicCost := 3;
    '5':
      MagicCost := 6;
    '6':
      if Screen.Keys.AreaMode <> DungeonRegion then
      begin
        PrintLeft('Not around here.');
        Exit
      end
      else
        MagicCost := 8;
    else
      PrintLeft('If you are trying to crash this game, it''s not working.');
      Exit;
  end;
  if MagicCost > Player.Mana then
  begin
    PrintLeft('Not enough Magic.');
    Exit
  end;
  Player.Mana := Player.Mana - MagicCost;
  MentalModifier := 0;
  if Player.Abilities.Intelligence > 10 then
    MentalModifier := (Player.Abilities.Intelligence - 10) * 2;
  if Player.Abilities.Intelligence < 5 then
    MentalModifier := (Player.Abilities.Intelligence - 5) * 2;
  Odds := Player.Abilities.Skills.MiscMagic / 1.1 + MentalModifier;
  Roll := Random(100) + 1;
  if Roll <= Odds then
  begin
    ResetStatusEffects;
    UpdateStats(2);
    case Key of
      '1':
        begin
          PrintLeft('Wizard Eye is now active.');
          Player.Effect := WizardEye;
          for Roll := 1 to 7 do
            for MagicCost := 1 to 7 do
              Screen.Visibility[Roll, MagicCost] := 1;
        end;
      '2':
        begin
          PrintLeft('Mystical Boost is now active.');
          Player.Effect := MysticalBoost;
          Roll := Random(5) + 11;
          if Player.Abilities.Skills.OffensiveMagic + Roll <= 100 then
            Player.Abilities.Skills.OffensiveMagic := Player.Abilities.Skills.OffensiveMagic + Roll
          else
            Player.Abilities.Skills.OffensiveMagic := 100;
        end;
      '3':
        begin
          PrintLeft('Heroism is now active.');
          Player.Effect := Heroism;
          Roll := Random(5) + 11;
          if Player.Abilities.Skills.Attack + Roll <= 100 then
            Player.Abilities.Skills.Attack := Player.Abilities.Skills.Attack + Roll
          else
            Player.Abilities.Skills.Attack := 100;
        end;
      '4':
        begin
          Roll := Random(11) + 10;
          if Player.Health + Roll <= Player.MaximumHealth then
            Player.Health := Player.Health + Roll
          else
            Player.Health := Player.MaximumHealth;
          PrintLeft('You feel better.');
          UpdateStats(1);
        end;
      '5':
        begin
          Roll := Random(16) + 25;
          if Player.Health + Roll <= Player.MaximumHealth then
            Player.Health := Player.Health + Roll
          else
            Player.Health := Player.MaximumHealth;
          PrintLeft('You feel better.');
          UpdateStats(1);
        end;
      '6':
        begin
          PrintLeft('Exiting the dungeon...');
          FadePalette(FadeOut);
          LoadRegion(WorldRegion);
          if Player.Effect <> WizardEye then
            UpdateVisibility(Player.WorldX, Player.WorldY);
          DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          FadePalette(FadeIn);
        end;
    end;
    SetPalette(0, 22);
    if Screen.Keys.SoundOn <> 0 then
    begin
      MagicSound;
      MagicSound2;
      MagicSound3
    end
    else
      Delay(40);
    SetPalette(0, 0);
    UpdateStats(2);
    if Screen.Keys.AreaMode <> WorldRegion then
      DrawTerrain(LocalX, LocalY)
    else
      DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
  end
  else
  begin
    PrintLeft('Your spell failed miserably.');
    UpdateStats(1);
  end;
end;

function AttemptClimb(ClimbKind: Byte): Boolean;
var
  Roll, StrengthModifier: ShortInt;
  Odds: Real;
begin
  StrengthModifier := 0;
  if Player.Abilities.Strength > 10 then
    StrengthModifier := (Player.Abilities.Strength - 10) * 2;
  if Player.Abilities.Strength < 5 then
    StrengthModifier := (Player.Abilities.Strength - 5) * 2;
  Odds := Player.Abilities.Skills.Climbing / 1.3 + StrengthModifier;
  if ClimbKind = 1 then
    Odds := Odds + 40;
  Roll := Random(100) + 1;
  if Roll <= Odds then
  begin
    if Screen.Keys.SoundOn <> 0 then
      CongratsSound;
    AttemptClimb := true;
  end
  else
  begin
    if Screen.Keys.SoundOn <> 0 then
      CrunchSound;
    PrintLeft('Ouch!  That hurts!  You blew it!');
    Player.Health := Player.Health - (Random(4) + 1);
    Roll := 1;
    UpdateStats(Roll);
    AttemptClimb := false;
  end;
end;

procedure ClimbWall;
var
  X, Y: Byte;
  Key: Char;
begin
  if Screen.Keys.AreaMode = WorldRegion then
  begin
    PrintLeft('What are you climbing?!?');
    Exit
  end;
  if (Screen.Keys.AreaMode = DungeonRegion) and (((Player.WorldX = 45) and (Player.WorldY = 4))
    or ((Player.WorldX = 105) and (Player.WorldY = 10))) then
  begin
    PrintLeft('What are you climbing?!?');
    Exit
  end;
  if ((Screen.Keys.AreaMode = TownRegion) and (Player.WorldX in [42, 43]) and (Player.WorldY = 41)
    and (DungeonLevel <> 1)) or ((Screen.Keys.AreaMode = DungeonRegion) and (Player.WorldX = 98)
    and (Player.WorldY in [93, 94]) and (DungeonLevel <> 1)) then
  begin
    PrintLeft('Do that at the top of the castle.');
    Exit
  end;
  X := LocalX;
  Y := LocalY;
  PrintLeft('Climb city wall or fence.  Which direction?');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    KeyRight:
      X := X + 1;
    KeyLeft:
      X := X - 1;
    KeyDown:
      Y := Y + 1;
    KeyUp:
      Y := Y - 1;
    else
      PrintLeft('Consult your DOS manual about the use of cursor keys.');
  end;
  case Screen.Keys.AreaMode of
    TownRegion:
      if ((X < 5) or (X > 46) or (Y < 5) or (Y > 46)) and (LocalMap^[X, Y] in [10, 13, 27]) then
      begin
        if AttemptClimb(0) then
        begin
          PrintLeft('You''re outta there!');
          if Player.Effect <> WizardEye then
            UpdateVisibility(X, Y);
          DrawTerrain(X, Y);
          LoadRegion(WorldRegion);
          if Player.Effect <> WizardEye then
            UpdateVisibility(Player.WorldX, Player.WorldY);
          DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
        end;
      end
      else
        if LocalMap^[X, Y] = 27 then
        begin
          if AttemptClimb(1) then
          begin
            PrintLeft('You made it!');
            if Player.Effect <> WizardEye then
              UpdateVisibility(X, Y);
            DrawTerrain(X, Y);
            LocalX := X;
            LocalY := Y;
          end;
        end
        else
          PrintLeft('Climb either the outer wall or fences.');
    DungeonRegion:
      if ((X < 5) or (X > 46) or (Y < 5) or (Y > 46)) and (LocalMap^[X, Y] in [17, 23, 25]) then
      begin
        if AttemptClimb(0) then
        begin
          PrintLeft('You''re outta there!');
          if Player.Effect <> WizardEye then
            UpdateVisibility(X, Y);
          DrawTerrain(X, Y);
          LoadRegion(WorldRegion);
          if Player.Effect <> WizardEye then
            UpdateVisibility(Player.WorldX, Player.WorldY);
          DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
        end;
      end
      else
        PrintLeft('Climb the outer wall only.');
    HeavenRegion:
      if LocalMap^[X, Y] = 13 then
      begin
        if AttemptClimb(1) then
        begin
          PrintLeft('You made it!');
          if Player.Effect <> WizardEye then
            UpdateVisibility(X, Y);
          DrawTerrain(X, Y);
          LocalX := X;
          LocalY := Y;
        end;
      end
      else
        PrintLeft('This is Heaven, fool.  Can''t climb clouds.');
  end;
end;

procedure UseStairs;
begin
  if Screen.Keys.AreaMode in [WorldRegion, HeavenRegion] then
  begin
    PrintLeft('There isn''t a staircase here now is there?');
    Exit;
  end;
  if Screen.Keys.AreaMode = TownRegion then
    case LocalMap^[LocalX, LocalY] of
      24:
        begin
          PrintLeft('Going up.');
          DungeonLevel := DungeonLevel - 1;
          LoadFloor;
          if Player.Effect <> WizardEye then
            UpdateVisibility(LocalX, LocalY);
          DrawTerrain(LocalX, LocalY);
        end;
      23:
        begin
          PrintLeft('Going down.');
          DungeonLevel := DungeonLevel + 1;
          LoadFloor;
          if Player.Effect <> WizardEye then
            UpdateVisibility(LocalX, LocalY);
          DrawTerrain(LocalX, LocalY);
        end;
      else
        PrintLeft('There isn''t a staircase here now is there?');
    end;
  if Screen.Keys.AreaMode = DungeonRegion then
    case LocalMap^[LocalX, LocalY] of
      13:
        begin
          PrintLeft('Going up.');
          DungeonLevel := DungeonLevel - 1;
          LoadFloor;
          if Player.Effect <> WizardEye then
            UpdateVisibility(LocalX, LocalY);
          DrawTerrain(LocalX, LocalY);
        end;
      14:
        begin
          PrintLeft('Going down.');
          DungeonLevel := DungeonLevel + 1;
          LoadFloor;
          if Player.Effect <> WizardEye then
            UpdateVisibility(LocalX, LocalY);
          DrawTerrain(LocalX, LocalY);
        end;
      else
        PrintLeft('There isn''t a staircase here now is there?');
    end;
end;

procedure ClearStatusArea;
var
  Buffer: Pointer;
  Size: Word;
begin
  Size := ImageSize(280, 40, 625, 128);
  GetMem(Buffer, Size);
  GetImage(280, 40, 625, 128, Buffer^);
  PutImage(280, 40, Buffer^, XorPut);
  FreeMem(Buffer, Size);
end;

procedure ShowSkillsAndPack;
var
  I, Slot, Bonus, SavedCondition: Byte;
  ItemText: TItemName;
  Key: Char;
  Number: string[1];
begin
  ClearStatusArea;
  SetColor(14);
  Str(Player.Abilities.Skills.Attack, ItemText);
  OutTextXY(280, 40, 'Fighting attack :' + ItemText);
  Str(Player.Abilities.Skills.Defense, ItemText);
  OutTextXY(280, 50, 'Fighting defense :' + ItemText);
  Str(Player.Abilities.Skills.OffensiveMagic, ItemText);
  OutTextXY(280, 60, 'Magic offensive :' + ItemText);
  Str(Player.Abilities.Skills.DefensiveMagic, ItemText);
  OutTextXY(280, 70, 'Magic defensive :' + ItemText);
  Str(Player.Abilities.Skills.MiscMagic, ItemText);
  OutTextXY(280, 80, 'Magic miscell. :' + ItemText);
  Str(Player.Abilities.Skills.LockPicking, ItemText);
  OutTextXY(280, 90, 'Lock picking :' + ItemText);
  Str(Player.Abilities.Skills.Climbing, ItemText);
  OutTextXY(280, 100, 'Climbing :' + ItemText);
  Str(Player.Abilities.Skills.Stealing, ItemText);
  OutTextXY(280, 110, 'Stealing :' + ItemText);
  Str(Player.Abilities.Skills.Perception, ItemText);
  OutTextXY(280, 120, 'Perception :' + ItemText);
  OutTextXY(470, 40, 'Backpack contains :');
  for I := 1 to 5 do
  begin
    DescribeWeapon(Player.Inventory.Backpack[I], ItemText, Slot, Bonus);
    Str(I, Number);
    if Player.Inventory.Backpack[I] = 0 then
      ItemText := 'Nothing';
    OutTextXY(470, I * 10 + 50, Number + '> ' + ItemText);
  end;
  PrintLeft('Do you want to swap or drop ? [S/D]');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  if Key in [#83, #115] then
  begin
    PrintLeft('Swap which weapon ?');
    repeat
      Key := ReadKey;
      if Key = #0 then
        Key := ReadKey;
    until Key in [#49, #50, #51, #52, #53];
    if Key = '1' then
      Slot := 1;
    if Key = '2' then
      Slot := 2;
    if Key = '3' then
      Slot := 3;
    if Key = '4' then
      Slot := 4;
    if Key = '5' then
      Slot := 5;
    I := Player.Abilities.Weapon;
    SavedCondition := Player.Condition.Values[0];
    Player.Condition.Values[0] := Player.Condition.Values[Slot];
    Player.Condition.Values[Slot] := SavedCondition;
    Player.Abilities.Weapon := Player.Inventory.Backpack[Slot];
    Player.Inventory.Backpack[Slot] := I;
    PrintLeft('Swapped.');
  end;
  if Key in [#68, #100] then
  begin
    PrintLeft('Drop which weapon ?');
    Key := ReadKey;
    if Key = #0 then
      Key := ReadKey;
    I := 0;
    case Key of
      '1':
        I := 1;
      '2':
        I := 2;
      '3':
        I := 3;
      '4':
        I := 4;
      '5':
        I := 5;
    end;
    if I > 0 then
    begin
      Player.Inventory.Backpack[I] := 0;
      PrintLeft('Dropped.');
    end;
  end;
  ClearStatusArea;
  DrawStatsPanel;
end;

procedure EnterStructure;
begin
  if Screen.Keys.AreaMode <> WorldRegion then
  begin
    PrintLeft('Enter what?!?');
    Exit
  end;
  if Screen.Keys.AreaMode = WorldRegion then
    case WorldMap^[Player.WorldX, Player.WorldY] of
      7, 11, 19, 18, 13:
        begin
          LoadRegion(DungeonRegion);
          ViewY := LocalY - 3;
          ViewX := LocalX - 3;
          if Player.Effect <> WizardEye then
            UpdateVisibility(LocalX, LocalY);
          DrawTerrain(LocalX, LocalY);
          DrawEntities(3);
        end;
      8, 9, 10, 17:
        begin
          LoadRegion(TownRegion);
          ViewY := LocalY - 3;
          ViewX := LocalX - 3;
          if Player.Effect <> WizardEye then
            UpdateVisibility(LocalX, LocalY);
          DrawTerrain(LocalX, LocalY);
          DrawEntities(3);
        end;
      16:
        PrintLeft('Hey! Get out of my ship!');
      else
        PrintLeft('Enter what?!?');
    end;
end;

procedure RejectResurrection;
var
  Key: Char;
begin
  PrintLeft('You proved yourself to be unworthy.');
  Delay(800);
  Delay(800);
  Delay(400);
  PrintLeft('DIE!!!!');
  Delay(800);
  Delay(800);
  Delay(400);
  Player.Health := 0;
  UpdateStats(1);
  PutImage(114, 57, ActorImages[8]^, 0);
  Delay(800);
  Delay(800);
  Delay(400);
  PrintLeft('ARRRRRRRRGGGGGHHHHHHHH!!!!');
  Delay(400);
  Delay(400);
  Delay(400);
  PutImage(114, 57, TileImages[12]^, 0);
  PrintLeft('Let''s have half a second of silence.');
  if Screen.Keys.SoundOn <> 0 then
    ReallyDeadSound;
  PrintLeft('Janitor Smith!!!');
  Delay(700);
  Delay(700);
  Delay(700);
  Delay(700);
  PrintLeft('Yes, my most gracious Gods!');
  Delay(200);
  Delay(200);
  Delay(200);
  if (LocalX - 3 = 20) and (LocalY - 2 = 5) then
  begin
    PutImage(6, 21, TileImages[4]^, 0);
  end;
  if ((LocalX = 27) or (LocalX = 25)) and (LocalY = 7) then
  begin
    PutImage(222, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(222, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(222, 57, TileImages[4]^, 0);
    PutImage(186, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(186, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(186, 57, TileImages[4]^, 0);
    PutImage(150, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(150, 57, ItemImages[20]^, 0);
    PrintLeft('OUCH! I stepped on a nail!!!');
    PutImage(150, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(150, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(150, 57, TileImages[4]^, 0);
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    PrintLeft('I used to be these guys'' A.P. Computer Science teacher.');
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(114, 57, TileImages[4]^, 0);
    PutImage(150, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(150, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(150, 57, TileImages[4]^, 0);
    PutImage(186, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(186, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(186, 57, TileImages[4]^, 0);
    PutImage(222, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(222, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(222, 57, TileImages[4]^, 0);
  end
  else
  begin
    PutImage(6, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(6, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(6, 57, TileImages[4]^, 0);
    PutImage(42, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(42, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(42, 57, TileImages[4]^, 0);
    PutImage(78, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(78, 57, ItemImages[20]^, 0);
    PrintLeft('OUCH! I stepped on a nail!!!');
    PutImage(78, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(78, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(78, 57, TileImages[4]^, 0);
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    PrintLeft('I used to be these guys'' A.P. Computer Science teacher.');
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(114, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(114, 57, TileImages[4]^, 0);
    PutImage(78, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(78, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(78, 57, TileImages[4]^, 0);
    PutImage(42, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(42, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(42, 57, TileImages[4]^, 0);
    PutImage(6, 57, ItemImages[7]^, 0);
    Delay(600);
    PutImage(6, 57, ItemImages[20]^, 0);
    Delay(600);
    PutImage(6, 57, TileImages[4]^, 0);
  end;
  PrintLeft('Next!!!');
  Delay(1000);
  Delay(700);
  Delay(700);
  Delay(400);
  PrintLeft('');
  PrintLeft('It seems that you are really gone this time.');
  PrintLeft('PRESS ANY KEY TO EXIT VAMPYR.');
  Key := ReadKey;
  CloseGraph;
  Halt(0);
end;

procedure GrantResurrection;
begin
  PrintLeft('You have proven yourself to be worthy.');
  Delay(700);
  Delay(700);
  Delay(400);
  PrintLeft('We''ll give you another chance.');
  Delay(700);
  Delay(700);
  Delay(400);
  LoadRegion(WorldRegion);
  LoadPlayerImage(Player.Race);
  PutImage(114, 57, PlayerImage^, 0);
  if Player.Effect <> WizardEye then
    UpdateVisibility(Player.WorldX, Player.WorldY);
  DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
end;

function ResurrectionScore: Byte;
var
  LuckBonus, ConstitutionBonus, CharismaBonus, Score: Byte;
begin
  LuckBonus := 0;
  ConstitutionBonus := 0;
  CharismaBonus := 0;
  if Player.Abilities.Constitution > 10 then
  begin
    ConstitutionBonus := (Player.Abilities.Constitution - 10) + (Player.Abilities.Constitution - 10) div 2;
    PrintLeft('Sturdy little fella...');
  end;
  if Player.Abilities.Charisma > 10 then
  begin
    CharismaBonus := (Player.Abilities.Charisma - 10) + (Player.Abilities.Charisma - 10) div 2;
    PrintLeft('Quite charming...');
    PrintLeft('Brain says, "Stop looking at him like that, Vic."');
    PrintLeft('Vic says, "What?!?!?!"');
    PrintLeft('Brian says, "Just joking around."');
  end;
  if Player.Abilities.Luck > 10 then
  begin
    LuckBonus := (Player.Abilities.Luck - 10) + (Player.Abilities.Luck - 10) div 2;
    PrintLeft('Quite lucky...');
  end;
  Score := Player.Level * 8 + LuckBonus + ConstitutionBonus + CharismaBonus;
  if Player.Equipment.Progress.Special.BlueRose <> 0 then
  begin
    Score := Score + 3;
    PrintLeft('Got the Blue Rose, OK!');
  end;
  if Player.Equipment.Progress.Special.RustArmor <> 0 then
  begin
    Score := Score + 6;
    PrintLeft('Learned Rust Armor, GOOD!');
  end;
  if Player.Equipment.Progress.Special.MetDalagash <> 0 then
  begin
    Score := Score + 10;
    PrintLeft('Met Dalagash, VERY GOOD!');
  end;
  ResurrectionScore := Score;
  Delay(800);
end;

procedure JudgePlayer;
var
  Roll, MissionPenalty: Byte;
  Odds: Integer;
begin
  PrintLeft('Who are you?  Oh, our player!');
  Delay(2000);
  PrintLeft('Hmmmmm... Let''s see... ' + Player.Name + '... Ah!  Found ya!');
  Delay(2000);
  PrintLeft('Vic says, "What do you think, Brian?"');
  Delay(2000);
  PrintLeft('Brian says, "Hmmmm... dunno... This is a tough one..."');
  Delay(2000);
  PrintLeft('Brian says, "Let''s check the computer on his progress."');
  Delay(2000);
  PrintLeft('Vic says, "Sounds good."');
  Delay(2000);
  Delay(2000);
  MissionPenalty := 0;
  if Player.Equipment.Progress.Missions.SageFound = 0 then
    MissionPenalty := 10;
  if Player.Equipment.Progress.Missions.TalismanFound = 0 then
    MissionPenalty := 25;
  if Player.Equipment.Progress.Missions.MyronLeaderChallenged = 0 then
    MissionPenalty := 40;
  if Player.Equipment.Progress.Missions.DalagashKnown = 0 then
    MissionPenalty := 50;
  if Player.Equipment.Progress.Missions.ParchmentFound = 0 then
    MissionPenalty := 70;
  if Player.Equipment.Progress.Missions.ParchmentFound <> 0 then
    PrintLeft('Completed first mission');
  if Player.Equipment.Progress.Missions.DalagashKnown <> 0 then
    PrintLeft('Completed second mission');
  if Player.Equipment.Progress.Missions.MyronLeaderChallenged <> 0 then
    PrintLeft('Completed third mission');
  if Player.Equipment.Progress.Missions.TalismanFound <> 0 then
    PrintLeft('Completed fourth mission');
  if Player.Equipment.Progress.Missions.SageFound <> 0 then
    PrintLeft('Completed fifth mission');
  Odds := ResurrectionScore - MissionPenalty;
  Roll := Random(100) + 1;
  PrintLeft('Well, alright, we''ve made our decision.');
  Delay(1200);
  if Roll <= Odds then
    GrantResurrection
  else
    RejectResurrection;
end;

procedure SpecialDialogue(Topic: Byte);
var
  I, J: Byte;
  Key: Char;
  Value: string[4];
  Reward: Integer;
begin
  case Topic of
    49:
      begin
        PrintLeft('Hello!  I''m the King''s wizard.');
        PrintLeft('I have created a new spell. Its called...');
        PrintLeft('Rust. For many months, I have done research');
        PrintLeft('on the Rust Monsters and Slimes.');
        PrintLeft('I was able to create this great spell.');
        PrintLeft('It can rust all your enemies'' metal armors.');
        PrintLeft('However, it requires a lot of Magic.');
        PrintLeft('I''ll teach it to you for 500 gold pieces. Ok?');
        PrintLeft('');
        repeat
          Key := ReadKey;
          if Key = #0 then
            Key := ReadKey;
        until UpCase(Key) in ['Y', 'N'];
        if (UpCase(Key) = 'Y') and (Player.Gold < 500) then
          PrintLeft('Sorry, sir, but you need 200 gold.');
        if (UpCase(Key) = 'Y') and (Player.Gold >= 500) then
        begin
          PrintLeft('Thank you! Here you go, sir!');
          SetPalette(0, 22);
          if Screen.Keys.SoundOn <> 0 then
          begin
            MagicSound;
            MagicSound2;
            MagicSound3
          end
          else
            Delay(40);
          SetPalette(0, 0);
          Player.Gold := Player.Gold - 500;
          UpdateStats(2);
          Player.Equipment.Progress.Special.RustArmor := 1;
          PrintLeft('Use this spell wisely.');
        end;
      end;
    50:
      begin
        for I := 1 to 5 do
          if Player.Equipment.ArmorAndMissions[I] = 1 then
            if Player.Equipment.Progress.Claims.MissionRewards[I] = 0 then
            begin
              Player.Equipment.Progress.Claims.MissionRewards[I] := 1;
              PrintLeft('Good! You have completed your mission!');
              if I = 1 then
              begin
                PrintLeft('The writing on this parchment is coded.');
                PrintLeft('I''ll have someone decipher it.');
              end;
              if I = 2 then
              begin
                PrintLeft('This Dalagash''s mad plan will destroy Quilinor!');
                PrintLeft('He mustn''t succeed!');
              end;
              if I = 3 then
              begin
                PrintLeft('The people of Myron thank you for all you''ve done!  While');
                PrintLeft('you were away at Myron, the parchment was decoded. It mentions');
                PrintLeft('something about a talisman that is being kept by a dragon in a');
                PrintLeft('dungeon up north. Dalagash wanted my clerics to go retrieve');
                PrintLeft('it. Apparently, without it, Dalagash could not invoke Vampyr.');
              end;
              if I = 4 then
              begin
                PrintLeft('Without the Talisman of Invocation, Dalagash''s plan will');
                PrintLeft('fail! However, we must make certain that it does.');
              end;
              if I = 5 then
              begin
                PrintLeft('While you were away, Dalagash''s minions came to the');
                PrintLeft('castle and stole the talisman!');
              end;
              PrintLeft('Your reward for completing your mission is:');
              case I of
                1:
                  Reward := 300;
                2:
                  Reward := 500;
                3:
                  Reward := 800;
                4:
                  Reward := 1200;
                5:
                  Reward := 1600;
              end;
              Str(Reward - 100, Value);
              PrintLeft(Value + ' gold pieces.');
              if Player.Gold + (Reward - 100) < 9999 then
                Player.Gold := Player.Gold + (Reward - 100)
              else
                Player.Gold := 9999;
              Str(Reward, Value);
              PrintLeft(Value + ' XPs.');
              Player.Experience := Player.Experience + Reward;
              UpdateStats(2);
            end;
        I := 0;
        if Player.Equipment.Progress.Missions.ParchmentFound = 0 then
        begin
          PrintLeft('Welcome, adventurer!');
          PrintLeft('I need you to preform a duty for me.');
          PrintLeft('Some of my clerics went to the forest in the northwest');
          PrintLeft('to investigate a gathering of monsters. However, they');
          PrintLeft('never came back. Go seek them. Bring back evidence');
          PrintLeft('of their whereabouts. You will be rewarded.');
          I := 1;
        end;
        if (Player.Equipment.Progress.Missions.DalagashKnown = 0) and (I = 0) then
        begin
          I := 1;
          PrintLeft('You mentioned someone named Dalagash. He seems to be');
          PrintLeft('the one who enslaved my clerics. Go find out who he is.');
        end;
        if (Player.Equipment.Progress.Missions.MyronLeaderChallenged = 0) and (I = 0) then
        begin
          I := 1;
          PrintLeft('The town of Myron was invaded by a band of evil clerics.');
          PrintLeft('Go kill their leader, and stop this invasion.');
        end;
        if (Player.Equipment.Progress.Missions.TalismanFound = 0) and (I = 0) then
        begin
          I := 1;
          PrintLeft('Go to the dragon''s lair up north and bring back the talisman.');
        end;
        if (Player.Equipment.Progress.Missions.SageFound = 0) and (I = 0) then
        begin
          I := 1;
          PrintLeft('A great sage has been missing ever since this Dalagash');
          PrintLeft('appeared. Go look for him. He might have the knowledge');
          PrintLeft('that could stop Dalagash once and for all.');
        end;
        if Player.Equipment.Progress.Claims.SageRewarded <> 0 then
          PrintLeft('Go to Vampyr''s Castle and stop Dalagash!!');
      end;
    51:
      JudgePlayer;
    52:
      begin
        if Player.Equipment.Progress.Special.BlueRose <> 0 then
        begin
          PrintLeft('Sorry. One blue rose per customer.');
          Exit
        end;
        PrintLeft(Encounters[2]^.Second);
        PrintLeft('I''ll sell it to you for 500 gold pieces. Deal? [Y/N]');
        repeat
          Key := ReadKey;
          if Key = #0 then
            Key := ReadKey;
        until UpCase(Key) in ['Y', 'N'];
        if UpCase(Key) = 'Y' then
        begin
          if Player.Gold < 500 then
          begin
            PrintLeft('Maybe some other day when you have the cash.');
            Exit
          end;
          Player.Gold := Player.Gold - 500;
          PrintLeft('Wise choice. It will save your life one day.');
          Player.Equipment.Progress.Special.BlueRose := 1;
          UpdateStats(2);
        end
        else
          PrintLeft('Ok, fine. You''ll regret it.');
      end;
    53:
      begin
        PrintLeft(Encounters[16]^.Second);
        if (Player.Equipment.Progress.Missions.ParchmentFound = 1)
          and (Player.Equipment.Progress.Missions.DalagashKnown = 1)
          and (Player.Equipment.Progress.Missions.MyronLeaderChallenged = 1)
          and (Player.Equipment.Progress.Missions.TalismanFound = 1)
          and (Player.Equipment.Progress.Missions.SageFound = 1) then
        begin
          PrintLeft('I offer to take you to the castle where The Evil resides.');
          PrintLeft('However, it''s a long and treacherous journey.');
          PrintLeft('I must ask for 2000 gold pieces in payment. Agreed?');
          repeat
            Key := ReadKey;
            if Key = #0 then
              Key := ReadKey;
          until UpCase(Key) in ['Y', 'N'];
          if UpCase(Key) = 'Y' then
          begin
            if Player.Gold < 2000 then
            begin
              PrintLeft('When you have the money, I''ll take you there.');
              Exit
            end;
            Player.Gold := Player.Gold - 2000;
            UpdateStats(1);
            PrintLeft('Well, let''s go...');
            LoadRegion(WorldRegion);
            Sail(17);
            DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          end
          else
            PrintLeft('Ok, maybe some other day, then.');
        end
        else
        begin
          PrintLeft('I would only take the hardiest of all adventurers');
          PrintLeft('to face the danger ahead. You are still too weak.');
        end;
      end;
    54:
      begin
        PrintLeft(Encounters[22]^.Second);
        Player.Equipment.Progress.Missions.DalagashKnown := 1;
        PrintLeft('You inquire about Dalagash.  I have a tale for you.');
        PrintLeft('Dalagash is a powerful magic user.  Not too long ago,');
        PrintLeft('He discovered the location of the tomb of Vampyr.  He');
        PrintLeft('has also learned the reason why the Summoning failed.');
        PrintLeft('With those knowledges, he will try to resurrect Vampyr.');
        PrintLeft('If he succeeds, Vampyr would again enslave the entire');
        PrintLeft('Quilinor like he has done before.  You must stop');
        PrintLeft('Dalagash to insure the safety of Quilinor.');
        PrintLeft('Run along now, before the guards catch you.');
      end;
    55:
      begin
        PrintLeft(Encounters[4]^.Second);
        Player.Equipment.Progress.Missions.ParchmentFound := 1;
        PrintLeft('< While he talked, you noticed a parchment on his desk. >');
        PrintLeft('< With your amazing thieving ability, you quickly snatched it. >');
        PrintLeft('... are you doing here? Well, just tell that ol... Hey! Give that back!');
        Encounters[4]^.State := 1;
        Encounters[0]^.State := 1;
        Encounters[1]^.State := 1;
        Encounters[2]^.State := 1;
      end;
    56:
      begin
        Player.Equipment.Progress.Missions.SageFound := 1;
        PrintLeft('I am a sage with great magical power. I have been alive ever');
        PrintLeft('since Vampyr''s first appearance in Quilinor. My magic has');
        PrintLeft('prolonged my life over the years. Anyway, I was captured not');
        PrintLeft('too long ago by Dalagash, who thought my knowledge was dangerous');
        PrintLeft('to the success of his plan. Now that you have found me, let me');
        PrintLeft('give you some infomation I discovered that are vital to stopping');
        PrintLeft('                ---<ANY KEY TO CONTINUE>---');
        Key := ReadKey;
        PrintLeft('this madness. 1) Vampyr''s castle is on the island of Calatiki.');
        PrintLeft('2) You must seek Dalagash first. He has the Keystone. Without');
        PrintLeft('it, you cannot enter the catabomb that contains Vampyr''s tomb.');
        PrintLeft('Anyway, Dalagash should be there already. Who knows, he might');
        PrintLeft('even has set up a laboratory to prepare himself for the invocation.');
        PrintLeft('Well, thanks again for rescuing me. Good luck, for Quilinor''s sake!');
        Encounters[4]^.State := 5;
      end;
    57:
      begin
        Player.Equipment.Progress.Special.MetDalagash := 1;
        PrintLeft(Encounters[2]^.Second);
        LocalMap^[Encounters[2]^.X, Encounters[2]^.Y] := Encounters[2]^.OldTile;
        Dispose(Encounters[2]);
        Encounters[2] := nil;
        if Player.Effect <> WizardEye then
          UpdateVisibility(LocalX, LocalY);
        DrawTerrain(LocalX, LocalY);
      end;
    65:
      begin
        PrintLeft(Encounters[0]^.Second);
        Encounters[0]^.State := 1;
        for J := 0 to 24 do
          if Encounters[J]^.Kind = 6 then
            Encounters[J]^.State := 1;
      end;
  end;
end;

procedure Talk;
var
  I, Roll, X, Y: Byte;
  Key: Char;
  ShowFirst, ShowSecond, Found: Boolean;
begin
  Found := false;
  ShowFirst := false;
  ShowSecond := false;
  if Screen.Keys.AreaMode <> WorldRegion then
  begin
    X := LocalX;
    Y := LocalY;
    PrintLeft('Talk.  Which direction?');
    Key := ReadKey;
    if Key = #0 then
      Key := ReadKey;
    case Key of
      KeyRight:
        X := X + 1;
      KeyLeft:
        X := X - 1;
      KeyDown:
        Y := Y + 1;
      KeyUp:
        Y := Y - 1;
      else
        PrintLeft('Consult your DOS manual about the use of cursor keys.');
        Found := true;
    end;
    if ((Screen.Keys.AreaMode = TownRegion) and (LocalMap^[X, Y] in [12, 21])) or ((Screen.Keys.AreaMode
      = HeavenRegion) and (LocalMap^[X, Y] in [19, 22])) then
      case Key of
        KeyRight:
          X := X + 1;
        KeyLeft:
          X := X - 1;
        KeyDown:
          Y := Y + 1;
        KeyUp:
          Y := Y - 1;
      end;
    for I := 0 to 24 do
      if Encounters[I] <> nil then
        if Encounters[I]^.X = X then
          if Encounters[I]^.Y = Y then
          begin
            Found := true;
            Roll := Random(5) + 1;
            if Roll > 2 then
              ShowFirst := true;
            if Roll < 3 then
            begin
              ShowFirst := true;
              ShowSecond := true
            end;
            { SPL followed by a raw character code selects special dialogue. }
            if (Encounters[I]^.First[1] = 'S') and (Encounters[I]^.First[2] = 'P')
              and (Encounters[I]^.First[3] = 'L') and (Encounters[I]^.First[4] = ' ') then
            begin
              SpecialDialogue(Ord(Encounters[I]^.First[5]));
              ShowFirst := false;
              ShowSecond := false;
            end
            else
            begin
              if EnemyTemplates[Encounters[I]^.Kind].Name = 'Merchant' then
              begin
                VisitMerchant(PInteractionRecord(Encounters[I]));
                ShowFirst := false;
                ShowSecond := false;
                Exit;
              end;
              if EnemyTemplates[Encounters[I]^.Kind].Name = 'Bard' then
              begin
                ShowFirst := true;
                ShowSecond := true
              end;
              if EnemyTemplates[Encounters[I]^.Kind].Name = 'Drunk' then
                if Player.Equipment.Progress.Special.BoughtDrinks = 1 then
                begin
                  ShowFirst := false;
                  ShowSecond := true
                end
                else
                begin
                  ShowFirst := true;
                  ShowSecond := false
                end;
            end;
            if ShowFirst = true then
              PrintLeft(Encounters[I]^.First);
            if ShowSecond = true then
              PrintLeft(Encounters[I]^.Second);
          end;
    if (Found = false) and (Screen.Keys.AreaMode = DungeonRegion) then
      for I := 1 to 3 do
        if ShortEntities[I]^.X = X then
          if ShortEntities[I]^.Y = Y then
          begin
            Found := true;
            PrintLeft('The monster doesn''t want to talk. He wants to eat.')
          end;
    if Found = false then
      PrintLeft('Talking to yourself again.  Tsk tsk tsk.');
  end
  else
    PrintLeft('No one wants to talk to you.');
end;

procedure CollectTreasure(var TreasureClass: Byte; Stealing: Byte);
var
  Gold, Item, Roll, Bonus: Byte;
  Key: Char;
  Added: Boolean;
  GoldText: string[3];
  Name: TItemName;
begin
  Item := 0;
  if TreasureClass = TreasureSmall then
  begin
    Gold := Random(35) + 5;
    Roll := Random(100) + 1;
    if Roll <= 20 then
      Item := Random(10) + 1;
  end;
  if TreasureClass = TreasureMedium then
  begin
    Gold := Random(65) + 20;
    Roll := Random(100) + 1;
    if Roll <= 30 then
      Item := Random(10) + 11;
  end;
  if TreasureClass = TreasureLarge then
  begin
    Gold := Random(130) + 50;
    Roll := Random(100) + 1;
    if Roll <= 30 then
      Item := Random(10) + 21;
  end;
  if Stealing = 1 then
  begin
    Gold := Gold div 5 + Gold div 5;
    Str(Gold, GoldText);
    PrintLeft('You stole ' + GoldText + ' gold pieces.');
    if Player.Gold + Gold <= 9999 then
      Player.Gold := Player.Gold + Gold
    else
      Player.Gold := 9999;
    UpdateStats(1);
  end
  else
  begin
    Str(Gold, GoldText);
    PrintLeft('You looted ' + GoldText + ' gold pieces.');
    if Player.Gold + Gold <= 9999 then
      Player.Gold := Player.Gold + Gold
    else
      Player.Gold := 9999;
    UpdateStats(1);
    if Item <> 0 then
    begin
      DescribeWeapon(Item, Name, Gold, Bonus);
      PrintLeft('You found a ' + Name + '.  Take it? [Y/N]');
      Key := ReadKey;
      if Key = #0 then
        Key := ReadKey;
      if UpCase(Key) <> 'N' then
      begin
        if (Player.Inventory.Backpack[1] > 0) and (Player.Inventory.Backpack[2] > 0)
          and (Player.Inventory.Backpack[3] > 0) and (Player.Inventory.Backpack[4] > 0)
          and (Player.Inventory.Backpack[5] > 0) then
        begin
          PrintLeft('your backpack is full.  Drop an item to make room? [Y/N]');
          Key := ReadKey;
          if Key = #0 then
            Key := ReadKey;
          if UpCase(Key) <> 'N' then
            ShowSkillsAndPack;
        end;
        Added := false;
        for Bonus := 1 to 5 do
          if (Player.Inventory.Backpack[Bonus] = 0) and (Added = false) then
          begin
            Player.Inventory.Backpack[Bonus] := Item;
            Added := true;
            PrintLeft('You got a ' + Name + '.');
          end;
      end
      else
        PrintLeft('Ok. fine. Your choice.');
    end;
  end;
end;

procedure Attack;
label
  1;

var
  Key: Char;
  I, X, Y, CombatResult: Byte;
begin
  CombatResult := NoTarget;
  if Screen.Keys.AreaMode = WorldRegion then
  begin
    X := Player.WorldX;
    Y := Player.WorldY
  end
  else
  begin
    X := LocalX;
    Y := LocalY
  end;
  PrintLeft('Attack.  Which direction?');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    KeyLeft:
      X := X - 1;
    KeyRight:
      X := X + 1;
    KeyDown:
      Y := Y + 1;
    KeyUp:
      Y := Y - 1;
    else
      PrintLeft('The cursor keys, fool.');
      Exit;
  end;
  if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
    for I := 1 to 3 do
      if ShortEntities[I] <> nil then
        if ShortEntities[I]^.X = X then
          if ShortEntities[I]^.Y = Y then
          begin
            CombatResult := ResolveCombat(ShortEntities[I]^.Kind, ShortEntities[I]^.State,
              ShortEntities[I]^.MemberCount);
            if CombatResult = CombatWon then
            begin
              if Screen.Keys.AreaMode = WorldRegion then
                WorldMap^[ShortEntities[I]^.X, ShortEntities[I]^.Y] := ShortEntities[I]^.OldTile;
              if Screen.Keys.AreaMode = DungeonRegion then
                LocalMap^[ShortEntities[I]^.X, ShortEntities[I]^.Y] := ShortEntities[I]^.OldTile;
              Dispose(ShortEntities[I]);
              ShortEntities[I] := nil;
            end;
          end;
  if Screen.Keys.AreaMode in [TownRegion, DungeonRegion, HeavenRegion] then
    for I := 0 to 24 do
      if Encounters[I] <> nil then
        if Encounters[I]^.X = X then
          if Encounters[I]^.Y = Y then
          begin
            if ((Screen.Keys.AreaMode = HeavenRegion) and (Encounters[I]^.Kind <> 2)) or (Screen.Keys.AreaMode
              = TownRegion) then
              AlertMonsters;
            if (Screen.Keys.AreaMode = DungeonRegion) and (Encounters[I]^.Kind = 11) and (DungeonLevel
              = 1) then
              goto 1;
            if (Screen.Keys.AreaMode = TownRegion) and (Encounters[I]^.Kind = 5) and (Player.WorldY = 92) then
            begin
              Player.Equipment.Progress.Missions.MyronLeaderChallenged := 1;
              SpecialDialogue(65);
            end;
            CombatResult := ResolveCombat(Encounters[I]^.Kind, Encounters[I]^.State,
              Encounters[I]^.MemberCount);
            if (Screen.Keys.AreaMode = DungeonRegion) and (Encounters[I]^.Kind = 11) and (DungeonLevel = 3)
              and (CombatResult = CombatWon) then
            begin
              LocalMap^[Encounters[I]^.X, Encounters[I]^.Y] := Encounters[I]^.OldTile;
              Encounters[I]^.Kind := 12;
              Encounters[I]^.State := 1;
              Encounters[I]^.MemberCount := 1;
              Encounters[I]^.First := 'HAH!!! You will die!!';
              Encounters[I]^.Second := 'A mortal can''t stop me.';
              Encounters[I]^.Y := Encounters[I]^.Y - 1;
              Encounters[I]^.OldTile := 11;
              CombatResult := 1;
              PrintLeft('Dalagash, with his last breath, says,');
              PrintLeft('"You''re too late!!!"');
            end;
            if CombatResult = CombatWon then
            begin
              if (Screen.Keys.AreaMode = HeavenRegion) and (Encounters[I]^.Kind = 2) then
              begin
                PrintLeft('In the distance, you hear voices...');
                PrintLeft('Brian and Vic say, "HAAAHAAhaaa haaaa!!! Bye Bye, Erik!"');
                PrintLeft('Brian says, "This player is OK!"');
                PrintLeft('Vic says, "I know! What guts!"');
                PrintLeft('Brian and Vic say, "All guards: leave this guy alone!"');
                PrintLeft('...and the voices stopped.');
              end;
              LocalMap^[Encounters[I]^.X, Encounters[I]^.Y] := Encounters[I]^.OldTile;
              Dispose(Encounters[I]);
              Encounters[I] := nil;
            end;
          end;
  if CombatResult = NoTarget then
    PrintLeft('Can''t kill inanimated objects now can we?');
  1:
  if (Screen.Keys.AreaMode = DungeonRegion) and (Encounters[I]^.Kind = 11) and (DungeonLevel = 1) then
    SpecialDialogue(57);
end;

function AttemptPickPocket: Boolean;
var
  DexterityModifier, CharismaModifier, LuckModifier: ShortInt;
  Odds: Real;
  Roll: Byte;
begin
  DexterityModifier := 0;
  CharismaModifier := 0;
  LuckModifier := 0;
  AttemptPickPocket := false;
  if not AvoidDetection then
  begin
    if Screen.Keys.SoundOn <> 0 then
      SirenSound;
    PrintLeft('The guy caught on and cried out for the guards!  Better run!');
    Suspicion := - 124;
    AlertMonsters;
  end
  else
  begin
    if Player.Abilities.Dexterity > 13 then
      DexterityModifier := (Player.Abilities.Dexterity - 13) * 2;
    if Player.Abilities.Dexterity < 7 then
      DexterityModifier := (Player.Abilities.Dexterity - 7) * 2;
    if Player.Abilities.Charisma > 10 then
      CharismaModifier := (Player.Abilities.Charisma - 10) * 2;
    if Player.Abilities.Charisma < 6 then
      CharismaModifier := (Player.Abilities.Charisma - 6) * 2;
    if Player.Abilities.Luck > 10 then
      LuckModifier := Player.Abilities.Luck - 10;
    if Player.Abilities.Luck < 5 then
      LuckModifier := Player.Abilities.Luck - 5;
    Odds := Player.Abilities.Skills.Stealing / 1.8 + DexterityModifier + CharismaModifier + LuckModifier;
    Roll := Random(100) + 1;
    if Roll <= Odds then
    begin
      if Screen.Keys.SoundOn <> 0 then
        CongratsSound;
      PrintLeft('Pretty slick!');
      AttemptPickPocket := true;
    end
    else
    begin
      PrintLeft('Nope.  Not slick enough...');
      if Suspicion < 100 then
        Suspicion := Suspicion + 4;
    end;
  end;
end;

procedure PickPockets;
var
  I, X, Y: Byte;
  Key: Char;
  Found: Boolean;
begin
  Found := false;
  if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
  begin
    PrintLeft('Not around here.');
    Exit
  end;
  X := LocalX;
  Y := LocalY;
  PrintLeft('Pick pockets.  Which direction?');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    KeyRight:
      X := X + 1;
    KeyLeft:
      X := X - 1;
    KeyDown:
      Y := Y + 1;
    KeyUp:
      Y := Y - 1;
    else
      PrintLeft('Consult your DOS manual about the use of cursor keys.');
      Found := true;
  end;
  for I := 0 to 24 do
    if Encounters[I] <> nil then
      if Encounters[I]^.X = X then
        if Encounters[I]^.Y = Y then
        begin
          Found := true;
          if AttemptPickPocket then
            CollectTreasure(EnemyTemplates[Encounters[I]^.Kind].TreasureClass, 1);
        end;
  if Found = false then
    PrintLeft('You must have 1000/20 vision or something...');
end;

procedure DescribeMonsterGroup(var Entity: TWanderingMonster);
var
  Group: TWanderingMonster;
  Value: string[2];
  Rating, Bonus: Byte;
  WeaponName, ArmorName: TItemName;
begin
  Group := Entity;
  PrintLeft(EnemyTemplates[Group.Kind].Name);
  Str(Group.MemberCount, Value);
  PrintLeft('There are ' + Value + ' of them altogether.');
  DescribeWeapon(EnemyTemplates[Group.Kind].Weapon, WeaponName, Rating, Bonus);
  DescribeArmor(EnemyTemplates[Group.Kind].Armor, ArmorName, Rating);
  PrintLeft('Weapon: ' + WeaponName);
  PrintLeft('Armor: ' + ArmorName);
end;

procedure DescribeEncounterGroup(var Entity: TMapCharacter);
var
  Group: TMapCharacter;
  Value: string[2];
  Rating, Bonus: Byte;
  WeaponName, ArmorName: TItemName;
begin
  Group := Entity;
  PrintLeft(EnemyTemplates[Group.Kind].Name);
  Str(Group.MemberCount, Value);
  PrintLeft('There are ' + Value + ' of them altogether.');
  DescribeWeapon(EnemyTemplates[Group.Kind].Weapon, WeaponName, Rating, Bonus);
  DescribeArmor(EnemyTemplates[Group.Kind].Armor, ArmorName, Rating);
  PrintLeft('Weapon: ' + WeaponName);
  PrintLeft('Armor: ' + ArmorName);
end;

procedure ReadSign(X, Y: Byte);
var
  I: Byte;
  SignFile: file;
  Sign: TSign;
begin
  Assign(SignFile, 'Sign.Dat');
  Reset(SignFile, SignRecordBytes);
  CheckIO;
  I := 0;
  repeat
    Seek(SignFile, SignAreaIndex * 3 + I);
    BlockRead(SignFile, Sign, 1);
    if (Sign.X = X) and (Sign.Y = Y) then
    begin
      I := 2;
      PrintLeft('Sign reads :');
      PrintLeft(Sign.First);
      PrintLeft(Sign.Second);
    end;
    I := I + 1;
  until I = 3;
  Close(SignFile);
end;

procedure Look;
var
  X, Y: Byte;
  Key: Char;
  I: Byte;
  Found: Boolean;
begin
  Found := false;
  if Screen.Keys.AreaMode = WorldRegion then
  begin
    X := Player.WorldX;
    Y := Player.WorldY
  end
  else
  begin
    X := LocalX;
    Y := LocalY
  end;
  PrintLeft('Look.  Which direction?');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    KeyRight:
      X := X + 1;
    KeyLeft:
      X := X - 1;
    KeyDown:
      Y := Y + 1;
    KeyUp:
      Y := Y - 1;
    else
      PrintLeft('Consult your DOS manual about the use of cursor keys.');
      Found := true;
  end;
  if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
    for I := 1 to 3 do
      if ShortEntities[I] <> nil then
        if ShortEntities[I]^.X = X then
          if ShortEntities[I]^.Y = Y then
          begin
            DescribeMonsterGroup(ShortEntities[I]^);
            Found := true;
          end;
  if Screen.Keys.AreaMode in [TownRegion, DungeonRegion, HeavenRegion] then
    for I := 0 to 24 do
      if Encounters[I] <> nil then
        if Encounters[I]^.X = X then
          if Encounters[I]^.Y = Y then
          begin
            DescribeEncounterGroup(Encounters[I]^);
            Found := true;
          end;
  if Found = false then
    if ((Screen.Keys.AreaMode = WorldRegion) and (WorldMap^[X, Y] = 5)) or ((Screen.Keys.AreaMode
      <> WorldRegion) and (LocalMap^[X, Y] = 5)) then
    begin
      ReadSign(X, Y);
      Found := true;
    end;
  if Found = false then
    PrintLeft('Huh?  Where?');
end;

procedure GetChest;
var
  X, Y: Byte;
  Key: Char;
begin
  if Screen.Keys.AreaMode = WorldRegion then
  begin
    PrintLeft('No chests around here.');
    Exit
  end
  else
  begin
    X := LocalX;
    Y := LocalY
  end;
  PrintLeft('Get chest.  Which direction?');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  case Key of
    KeyRight:
      X := X + 1;
    KeyLeft:
      X := X - 1;
    KeyDown:
      Y := Y + 1;
    KeyUp:
      Y := Y - 1;
    else
      PrintLeft('Consult your DOS manual about the use of cursor keys.');
  end;
  if LocalMap^[X, Y] = 7 then
  begin
    CollectTreasure(AreaTreasureClass, 0);
    case Screen.Keys.AreaMode of
      TownRegion:
        LocalMap^[X, Y] := 9;
      DungeonRegion:
        LocalMap^[X, Y] := 16;
      HeavenRegion:
        LocalMap^[X, Y] := 12;
    end;
    DrawTerrain(LocalX, LocalY);
  end
  else
    PrintLeft('You need a new pair of glasses.');
end;

procedure Camp;
var
  RestTurns, I, J: Byte;
  Key: Char;
  Interrupted: Boolean;
begin
  if Screen.Keys.AreaMode <> WorldRegion then
  begin
    PrintLeft('Resting is for outdoors only.');
    Exit
  end;
  PrintLeft('Rest here? [Y/N]');
  Key := ReadKey;
  if Key = #0 then
    Key := ReadKey;
  if Key in ['N', 'n'] then
  begin
    PrintLeft('Stop bothering me, then.');
    Exit
  end;
  PrintLeft('Ok... you are dozing off...');
  PrintLeft('Zzzzzzzzz......');
  FadePalette(FadeOut);
  RestTurns := Random(4) + 3;
  for I := 1 to RestTurns do
  begin
    SpawnEncounters;
    for J := 1 to 3 do
    begin
      Interrupted := false;
      if ShortEntities[J] <> nil then
        Interrupted := CheckOutdoorContact(Combat.PWanderingMonster(ShortEntities[J]));
      if Interrupted <> false then
      begin
        FadePalette(FadeIn);
        PrintLeft('Suddenly, you''re awaken!!!!');
        MoveEncounters;
        DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
        Exit;
      end;
    end;
    MoveEncounters;
    DrawEntities(3);
    if Screen.Keys.AreaMode <> WorldRegion then
      DrawTerrain(LocalX, LocalY)
    else
      DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
  end;
  Player.Health := Player.Health + (RestTurns + 5) + Random(5);
  if Player.Health > Player.MaximumHealth then
    Player.Health := Player.MaximumHealth;
  Player.Mana := Player.Mana + (RestTurns + 5) + Random(5);
  if Player.Mana > Player.MaximumMana then
    Player.Mana := Player.MaximumMana;
  UpdateStats(2);
  FadePalette(FadeIn);
  PrintLeft('You feel better.');
end;

procedure CheckPerception(var X, Y: Byte; var HearMonsters: Boolean);
var
  DX, DY, Roll, Modifier, I, Nearest: ShortInt;
  Odds, Distance, NearestDistance: Real;
  NorthSouth, EastWest: string[5];
begin
  if Screen.Keys.AreaMode = HeavenRegion then
    Exit;
  NearestDistance := 10000;
  Modifier := 0;
  if Modifier > 12 then
    Modifier := Modifier - 12;
  if Modifier < 6 then
    Modifier := Modifier - 6;
  Odds := Player.Abilities.Skills.Perception / 1.2 + Modifier;
  Roll := Random(100) + 1;
  if Screen.Keys.AreaMode = WorldRegion then
  begin
    if (Roll <= Odds) and (HearMonsters <> false) then
    begin
      for I := 1 to 3 do
        if ShortEntities[I] <> nil then
        begin
          Distance := Sqrt(Sqr(X - ShortEntities[I]^.X) + Sqr(Y - ShortEntities[I]^.Y));
          if Distance < NearestDistance then
          begin
            NearestDistance := Distance;
            Nearest := I
          end;
        end;
      if (ShortEntities[1] <> nil) or (ShortEntities[2] <> nil) or (ShortEntities[3] <> nil) then
      begin
        DY := ShortEntities[Nearest]^.Y - Y;
        DX := ShortEntities[Nearest]^.X - X;
        case DY of
          - 127..- 1:
            NorthSouth := 'north';
          0:
            NorthSouth := '';
          1..127:
            NorthSouth := 'south';
        end;
        case DX of
          - 127..- 1:
            EastWest := 'west';
          0:
            EastWest := '';
          1..127:
            EastWest := 'east';
        end;
        PrintLeft('You heard noises coming from the ' + NorthSouth + EastWest + '...');
      end;
    end;
  end
  else
    if Roll <= Odds then
    begin
      case Screen.Keys.AreaMode of
        TownRegion:
          I := 8;
        DungeonRegion:
          I := 18;
      end;
      if LocalMap^[X - 1, Y] = I then
        PrintLeft('You noticed a secret door to the left.');
      if LocalMap^[X, Y - 1] = I then
        PrintLeft('You noticed a secret door to the north.');
      if LocalMap^[X + 1, Y] = I then
        PrintLeft('You noticed a secret door to the right.');
      if LocalMap^[X, Y + 1] = I then
        PrintLeft('You noticed a secret door to the south.');
    end;
end;
{ Display ordering information. }

procedure ShowOrderInfo;
var
  Initial: Char;
begin
  Initial := #73;
  PrintLeft(Initial + 'f' + ' ' + 'y' + 'o' + 'u' + ' ' + 'f' + 'i' + 'n' + 'd' + ' ' + 't' + 'h' + 'i' + 's'
    + ' ' + 'p' + 'r' + 'o' + 'g' + 'r' + 'a' + 'm' + ' ' + 'e' + 'n' + 't' + 'e' + 'r' + 't' + 'a' + 'i'
    + 'n' + 'i' + 'n' + 'g' + ',');
  Initial := #112;
  PrintLeft(Initial + 'l' + 'e' + 'a' + 's' + 'e' + ' ' + 's' + 'e' + 'n' + 'd' + ' ' + 'y' + 'o' + 'u' + 'r'
    + ' ' + 'o' + 'r' + 'd' + 'e' + 'r' + 's' + ' ' + 'o' + 'r' + ' ' + 'c' + 'o' + 'n' + 't' + 'r' + 'i'
    + 'b' + 'u' + 't' + 'i' + 'o' + 'n' + 's' + ' ' + 't' + 'o' + ':');
  Initial := #86;
  PrintLeft(Initial + 'i' + 'c' + 't' + 'o' + 'r' + ' ' + 'H' + '.' + ' ' + 'S' + 'h' + 'a' + 'o' + ' ' + ' '
    + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + 'B' + 'r' + 'i' + 'a' + 'n' + ' ' + 'J' + '.'
    + ' ' + 'W' + 'e' + 's' + 't' + 'o' + 'n');
  Initial := #56;
  PrintLeft(Initial + '9' + '0' + '2' + ' ' + 'S' + 'p' + 'u' + 'r' + ' ' + 'R' + 'd' + ' ' + ' ' + ' ' + ' '
    + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + ' ' + '  ' + '6' + '9' + '4' + '1' + ' ' + 'C' + 'o' + 't' + 't'
    + 'o' + 'n' + 't' + 'a' + 'i' + 'l' + ' ' + 'C' + 't');
  Initial := #83;
  PrintLeft(Initial + 'p' + 'r' + 'i' + 'n' + 'g' + 'f' + 'i' + 'e' + 'l' + 'd' + ',' + ' ' + 'V' + 'A' + ' '
    + '2' + '2' + '1' + '5' + '3' + ' ' + ' ' + ' ' + ' ' + 'S' + 'p' + 'r' + 'i' + 'n' + 'g' + 'f' + 'i'
    + 'e' + 'l' + 'd' + ',' + ' ' + 'V' + 'A' + ' ' + '2' + '2' + '1' + '5' + '3');
  Initial := #80;
  PrintLeft('');
  PrintLeft(Initial + 'l' + 'e' + 'a' + 's' + 'e' + ' ' + 'r' + 'e' + 'f' + 'e' + 'r' + ' ' + 't' + 'o' + ' '
    + 'V' + 'A' + 'M' + 'P' + 'Y' + 'R' + '.' + 'D' + 'O' + 'C' + ' ' + 'f' + 'o' + 'r' + ' ' + 'm' + 'o'
    + 'r' + 'e' + ' ' + 'd' + 'e' + 't' + 'a' + 'i' + 'l' + 's' + '.');
end;
begin
  BreakCheck := 0;
  EOFCheck := 0;
  VideoDirect := 1;
  SnowCheck := 0;
  LeftMessageLine := 1;
  InitDisplay;
  GetDir(0, Player.Name);
  if (Player.Name[1] = 'A') or (Player.Name[1] = 'B') then
  begin
    Assign(GameFile, 'Enconter.set');
    Reset(GameFile, EncounterRecordBytes);
    if IOResult <> 0 then
    begin
      Close(GameFile);
      Delay(2000);
      while IOResult <> 0 do
      begin
        ClearDevice;
        SetColor(12);
        OutTextXY(0, 0, 'Please insert disk 2 in drive ' + Player.Name[1]);
        OutTextXY(0, 9, 'and press any key when ready...');
        Screen.Keys.Reply := ReadKey;
        Assign(GameFile, 'Enconter.set');
        Reset(GameFile, EncounterRecordBytes);
      end;
    end;
    Close(GameFile);
  end;
  LoadPlayer;
  Screen.Keys.Key := '~';
  InitWorld;
  Screen.Keys.HearMonsters := true;
  Randomize;
  repeat
    if KeyPressed then
    begin
      Screen.Keys.Extended := false;
      Screen.Keys.Key := ReadKey;
      if Screen.Keys.Key = #0 then
      begin
        Screen.Keys.Extended := true;
        Screen.Keys.Key := ReadKey
      end;
      case UpCase(Screen.Keys.Key) of
        'M':
          if Screen.Keys.Extended <> false then
          begin
            if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
              SpawnEncounters;
            if Player.Health > 0 then
              MoveEncounters;
            if Player.Effect <> NoEffect then
              Player.Inventory.EffectTurns := Player.Inventory.EffectTurns + 1;
            if Screen.Keys.AreaMode = WorldRegion then
            begin
              if BlocksMovement[WorldMap^[Player.WorldX + 1, Player.WorldY]] = 0 then
              begin
                Player.WorldX := Player.WorldX + 1;
                ViewX := ViewX + 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(Player.WorldX, Player.WorldY);
                DrawEntities(3);
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
                CheckPerception(Player.WorldX, Player.WorldY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Blocked!');
                DrawEntities(3);
                FlushKeyboard;
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
              end;
            end
            else
            begin
              if BlocksMovement[LocalMap^[LocalX + 1, LocalY]] = 0 then
              begin
                LocalX := LocalX + 1;
                ViewX := ViewX + 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(LocalX, LocalY);
                RedrawAfterMovement(6);
                DrawTerrain(LocalX, LocalY);
                CheckPerception(LocalX, LocalY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Watch where you''re going!');
                DrawEntities(3);
                FlushKeyboard;
                DrawTerrain(LocalX, LocalY);
              end;
            end;
          end
          else
            CastMiscSpell;
        'K':
          if Screen.Keys.Extended <> false then
          begin
            if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
              SpawnEncounters;
            if Player.Health > 0 then
              MoveEncounters;
            if Player.Effect <> NoEffect then
              Player.Inventory.EffectTurns := Player.Inventory.EffectTurns + 1;
            if Screen.Keys.AreaMode = WorldRegion then
            begin
              if BlocksMovement[WorldMap^[Player.WorldX - 1, Player.WorldY]] = 0 then
              begin
                Player.WorldX := Player.WorldX - 1;
                ViewX := ViewX - 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(Player.WorldX, Player.WorldY);
                DrawEntities(3);
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
                CheckPerception(Player.WorldX, Player.WorldY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Blocked!');
                DrawEntities(3);
                FlushKeyboard;
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
              end;
            end
            else
            begin
              if BlocksMovement[LocalMap^[LocalX - 1, LocalY]] = 0 then
              begin
                LocalX := LocalX - 1;
                ViewX := ViewX - 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(LocalX, LocalY);
                RedrawAfterMovement(4);
                DrawTerrain(LocalX, LocalY);
                CheckPerception(LocalX, LocalY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Watch where you''re going!');
                DrawEntities(3);
                FlushKeyboard;
                DrawTerrain(LocalX, LocalY);
              end;
            end;
          end
          else
            UseStairs;
        'H':
          if Screen.Keys.Extended <> false then
          begin
            if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
              SpawnEncounters;
            if Player.Health > 0 then
              MoveEncounters;
            if Player.Effect <> NoEffect then
              Player.Inventory.EffectTurns := Player.Inventory.EffectTurns + 1;
            if Screen.Keys.AreaMode = WorldRegion then
            begin
              if BlocksMovement[WorldMap^[Player.WorldX, Player.WorldY - 1]] = 0 then
              begin
                Player.WorldY := Player.WorldY - 1;
                ViewY := ViewY - 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(Player.WorldX, Player.WorldY);
                DrawEntities(3);
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
                CheckPerception(Player.WorldX, Player.WorldY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Blocked!');
                DrawEntities(3);
                FlushKeyboard;
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
              end;
            end
            else
            begin
              if BlocksMovement[LocalMap^[LocalX, LocalY - 1]] = 0 then
              begin
                LocalY := LocalY - 1;
                ViewY := ViewY - 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(LocalX, LocalY);
                RedrawAfterMovement(8);
                DrawTerrain(LocalX, LocalY);
                CheckPerception(LocalX, LocalY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Watch where you''re going!');
                DrawEntities(3);
                FlushKeyboard;
                DrawTerrain(LocalX, LocalY);
              end;
            end;
          end;
        'P':
          if Screen.Keys.Extended <> false then
          begin
            if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
              SpawnEncounters;
            if Player.Health > 0 then
              MoveEncounters;
            if Player.Effect <> NoEffect then
              Player.Inventory.EffectTurns := Player.Inventory.EffectTurns + 1;
            if Screen.Keys.AreaMode = WorldRegion then
            begin
              if BlocksMovement[WorldMap^[Player.WorldX, Player.WorldY + 1]] = 0 then
              begin
                Player.WorldY := Player.WorldY + 1;
                ViewY := ViewY + 1;
                if Player.Effect <> WizardEye then
                  UpdateVisibility(Player.WorldX, Player.WorldY);
                DrawEntities(3);
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
                CheckPerception(Player.WorldX, Player.WorldY, Screen.Keys.HearMonsters);
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Blocked!');
                DrawEntities(3);
                FlushKeyboard;
                DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
              end;
            end
            else
            begin
              if BlocksMovement[LocalMap^[LocalX, LocalY + 1]] = 0 then
              begin
                LocalY := LocalY + 1;
                if LocalY <= 47 then
                begin
                  ViewY := ViewY + 1;
                  if Player.Effect <> WizardEye then
                    UpdateVisibility(LocalX, LocalY);
                  RedrawAfterMovement(2);
                  DrawTerrain(LocalX, LocalY);
                  CheckPerception(LocalX, LocalY, Screen.Keys.HearMonsters);
                end
                else
                begin
                  LoadRegion(WorldRegion);
                  if Player.Effect <> WizardEye then
                    UpdateVisibility(Player.WorldX, Player.WorldY);
                  FlushKeyboard;
                  DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
                end;
              end
              else
              begin
                if Screen.Keys.SoundOn <> 0 then
                  PunchSound;
                PrintLeft('Watch where you''re going!');
                DrawEntities(3);
                FlushKeyboard;
                DrawTerrain(LocalX, LocalY);
              end;
            end;
          end
          else
            PickPockets;
        'Q':
          begin
            PrintLeft('Are you sure? [Y/N]');
            Screen.Keys.Reply := ReadKey;
            if Screen.Keys.Reply = #0 then
              Screen.Keys.Reply := ReadKey;
            if UpCase(Screen.Keys.Reply) = 'Y' then
              goto 1
            else
              PrintLeft('Stop messing around then!');
          end;
        'E':
          EnterStructure;
        'S':
          if Screen.Keys.AreaMode <> WorldRegion then
            PrintLeft('Only on land.')
          else
          begin
            PrintLeft('Save the game? [Y/N]');
            Screen.Keys.Reply := ReadKey;
            if Screen.Keys.Reply = #0 then
              Screen.Keys.Reply := ReadKey;
            if UpCase(Screen.Keys.Reply) = 'Y' then
            begin
              SavePlayer;
              PrintLeft('Saved.')
            end
            else
              PrintLeft('Not saved.');
          end;
        'A':
          begin
            Attack;
            DrawEntities(3);
            if Player.Health > 0 then
              MoveEncounters;
            if Screen.Keys.AreaMode <> WorldRegion then
              DrawTerrain(LocalX, LocalY)
            else
              DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          end;
        'I':
          begin
            PrintLeft('Inspect weapon or armor? [W/A]');
            Screen.Keys.Key := ReadKey;
            if Screen.Keys.Key = #0 then
              Screen.Keys.Key := ReadKey;
            if not (UpCase(Screen.Keys.Key) in ['W', 'A']) then
              PrintLeft('That wasn''t W or A now was it?')
            else
            begin
              if UpCase(Screen.Keys.Key) = 'W' then
                if Player.Abilities.Weapon = 0 then
                  PrintLeft('Nice and big hands you''ve got...')
                else
                begin
                  PrintLeft('The weapon in your hand looks...');
                  PrintRating(1, Player.Abilities.Weapon, ShortInt(Player.Condition.Values[0]), 0);
                end;
              if UpCase(Screen.Keys.Key) = 'A' then
                if Player.Equipment.Armor = 0 then
                  PrintLeft('You need to have your toenails cut...')
                else
                begin
                  PrintLeft('The armor you''re wearing looks...');
                  PrintRating(0, Player.Equipment.Armor, Player.ArmorCondition, 0);
                end;
            end;
          end;
        'U':
          begin
            PickLock;
            DrawEntities(3);
            if Player.Health > 0 then
              MoveEncounters;
            if Screen.Keys.AreaMode <> WorldRegion then
              DrawTerrain(LocalX, LocalY)
            else
              DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          end;
        'C':
          begin
            ClimbWall;
            DrawEntities(3);
            if Player.Health > 0 then
              MoveEncounters;
            if Screen.Keys.AreaMode <> WorldRegion then
              DrawTerrain(LocalX, LocalY)
            else
              DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          end;
        #13:
          begin
            PrintLeft('Pass.');
            SpawnEncounters;
            if Player.Health > 0 then
              MoveEncounters;
            DrawEntities(3);
            if Screen.Keys.AreaMode <> WorldRegion then
              DrawTerrain(LocalX, LocalY)
            else
              DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          end;
        'Z':
          ShowSkillsAndPack;
        'T':
          Talk;
        'L':
          Look;
        'G':
          begin
            GetChest;
            DrawEntities(3);
            if Player.Health > 0 then
              MoveEncounters;
            if Screen.Keys.AreaMode <> WorldRegion then
              DrawTerrain(LocalX, LocalY)
            else
              DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
          end;
        'R':
          Camp;
        #3:
          begin
            for Screen.Keys.I := 1 to 7 do
              PutImage(12, Screen.Keys.I * 9 + 125, BlankMessage^, 0);
            LeftMessageLine := 1;
          end;
        #19:
          begin
            Screen.Keys.SoundOn := Ord(Screen.Keys.SoundOn = 0);
            if Screen.Keys.SoundOn = 1 then
              PrintLeft('Sound On');
            if Screen.Keys.SoundOn = 0 then
              PrintLeft('Sound Off');
          end;
        #16:
          begin
            Screen.Keys.HearMonsters := not Screen.Keys.HearMonsters;
            if Screen.Keys.HearMonsters <> false then
              PrintLeft('Perception check On');
            if Screen.Keys.HearMonsters = false then
              PrintLeft('Perception check Off');
          end;
        'O':
          begin
            PrintLeft('Reload the old saved game? [Y/N]');
            Screen.Keys.Reply := ReadKey;
            if Screen.Keys.Reply = #0 then
              Screen.Keys.Reply := ReadKey;
            if UpCase(Screen.Keys.Reply) <> 'Y' then
              PrintLeft('Oh, ok.')
            else
            begin
              LoadPlayer;
              LoadRegion(WorldRegion);
              LoadPlayerImage(Player.Race);
              PutImage(114, 57, PlayerImage^, 0);
              if Player.Effect <> WizardEye then
                UpdateVisibility(Player.WorldX, Player.WorldY);
              DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
              UpdateStats(2);
            end;
          end;
        #9:
          ShowOrderInfo;
      end;
      if (Screen.Keys.AreaMode = DungeonRegion) and (LocalMap^[LocalX, LocalY] = 9) then
      begin
        PrintLeft('Lava!!!');
        Player.Health := Player.Health - (Random(7) + 7);
        UpdateStats(1);
      end;
    end;
    if Screen.Keys.AreaMode = WorldRegion then
      for Screen.Keys.I := 1 to 3 do
        if ShortEntities[Screen.Keys.I] <> nil then
          if (Abs(ShortEntities[Screen.Keys.I]^.X - Player.WorldX) > 12)
            or (Abs(ShortEntities[Screen.Keys.I]^.Y - Player.WorldY) > 12) then
          begin
            WorldMap^[ShortEntities[Screen.Keys.I]^.X, ShortEntities[Screen.Keys.I]^.Y]
              := ShortEntities[Screen.Keys.I]^.OldTile;
            Dispose(ShortEntities[Screen.Keys.I]);
            ShortEntities[Screen.Keys.I] := nil;
          end;
    if Screen.Keys.AreaMode = DungeonRegion then
      for Screen.Keys.I := 1 to 3 do
        if ShortEntities[Screen.Keys.I] <> nil then
          if (Abs(ShortEntities[Screen.Keys.I]^.X - LocalX) > 8) or (Abs(ShortEntities[Screen.Keys.I]^.Y
            - LocalY) > 8) then
          begin
            LocalMap^[ShortEntities[Screen.Keys.I]^.X, ShortEntities[Screen.Keys.I]^.Y]
              := ShortEntities[Screen.Keys.I]^.OldTile;
            Dispose(ShortEntities[Screen.Keys.I]);
            ShortEntities[Screen.Keys.I] := nil;
          end;
    if (Player.Health <= 0) and (Player.Race < 4) then
    begin
      LoadPlayerImage(6);
      PutImage(114, 57, PlayerImage^, 0);
      if Screen.Keys.SoundOn <> 0 then
        RipSound;
      if Screen.Keys.AreaMode = HeavenRegion then
      begin
        PrintLeft('Sorry, but if you die in Heaven, you''re dead...');
        Delay(1000);
        PrintLeft('...FOR GOOD!');
        Delay(1000);
        PrintLeft('PRESS ANY KEY TO EXIT VAMPYR.');
        Screen.Keys.Key := ReadKey;
        goto 1;
      end;
      PrintLeft('It seems that you were blown away...');
      LoadRegion(HeavenRegion);
      if Player.Effect <> WizardEye then
        UpdateVisibility(LocalX, LocalY);
      DrawTerrain(LocalX, LocalY);
    end;
    if (Player.Health <= 0) and (Player.Race > 3) then
    begin
      PrintLeft('No, Superior Races can''t die.');
      Delay(800);
      PrintLeft('Returning full power.');
      Delay(800);
      Player.Health := Player.MaximumHealth;
      Player.Mana := Player.MaximumMana;
      UpdateStats(1);
    end;
    if Player.Inventory.EffectTurns > 100 then
    begin
      PrintLeft('Your misc. spell has just ended.');
      ResetStatusEffects;
      UpdateStats(2);
    end;
    if Screen.Keys.AreaMode = WorldRegion then
    begin
      ViewY := Player.WorldY - 3;
      ViewX := Player.WorldX - 3
    end
    else
    begin
      ViewY := LocalY - 3;
      ViewX := LocalX - 3
    end;
    AnimateTerrain(1);
    if not KeyPressed then
      DrawEntities(1);
    if not KeyPressed then
      AnimateTerrain(2);
    if not KeyPressed then
      DrawEntities(2);
  until Player.Equipment.Progress.Claims.VampyrDefeated <> 0;
  ShowEnding;
  1:
  if Screen.Keys.AreaMode = WorldRegion then
    FreeMem(WorldMap, WorldMapBytes)
  else
    FreeMem(LocalMap, LocalMapBytes);
  ImageSizeBytes := ImageSize(1, 1, 36, 18);
  for Screen.Keys.I := 0 to 19 do
    FreeMem(TileImages[Screen.Keys.I], ImageSizeBytes);
  for Screen.Keys.I := 0 to 13 do
    FreeMem(ActorImages[Screen.Keys.I], ImageSizeBytes);
  FreeMem(BlankTileImage, ImageSizeBytes);
  FreeMem(PlayerImage, ImageSizeBytes);
  ImageSizeBytes := ImageSize(12, 1, 631, 8);
  FreeMem(BlankMessage, ImageSizeBytes);
  ImageSizeBytes := ImageSize(12, 1, 631, 54);
  FreeMem(MessageScroll, ImageSizeBytes);
  CloseGraph;
end.
