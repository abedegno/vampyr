unit Shops;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}
{$I-}

interface

uses BGICompat, DosCompat, TextIO, Combat, World, Title, GameIO, Music, Globals, GameFiles;

procedure Sail(RouteRecord: Byte);
procedure ShowEnding;

type
  TInteractionRecord = Globals.TMapCharacter;
  PInteractionRecord = ^TInteractionRecord;
  TLocalMap = array[1..50, 1..50] of Byte;
  TWorldMap = array[1..110, 1..100] of Byte;

var
  LocalMap: ^TLocalMap absolute Globals.LocalMap;
  BlocksSight: array[0..29] of Byte absolute Globals.BlocksSight;
  WorldMap: ^TWorldMap absolute Globals.WorldMap;

procedure VisitMerchant(person: PInteractionRecord);

implementation

procedure Sail(RouteRecord: Byte);
var
  i, destX, destY: Byte;
  Course: array[1..25] of Byte;
  portAnnounced: Boolean;
begin
  ResetStatusEffects;
  PrintLeft('Full sail ahead...');
  case RouteRecord of
    0:
      begin
        Player.WorldX := 15;
        Player.WorldY := 58;
        destX := 19;
        destY := 84
      end;
    2:
      begin
        Player.WorldX := 19;
        Player.WorldY := 85;
        destX := 16;
        destY := 58
      end;
    4:
      begin
        Player.WorldX := 42;
        Player.WorldY := 81;
        destX := 56;
        destY := 91
      end;
    5:
      begin
        Player.WorldX := 55;
        Player.WorldY := 91;
        destX := 16;
        destY := 58
      end;
    8:
      begin
        Player.WorldX := 55;
        Player.WorldY := 91;
        destX := 46;
        destY := 44
      end;
    11:
      begin
        Player.WorldX := 88;
        Player.WorldY := 59;
        destX := 46;
        destY := 44
      end;
    17:
      begin
        Player.WorldX := 88;
        Player.WorldY := 59;
        destX := 88;
        destY := 93
      end
  end;
  PutImage(114, 57, TileImages[9]^, 0);
  UpdateVisibility(Player.WorldX, Player.WorldY);
  DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
  AssignGameFile(GameFile, 'Boat.Dat');
  Reset(GameFile, BoatCourseBytes);
  CheckIO;
  portAnnounced := False;
  repeat
    Seek(GameFile, RouteRecord);
    BlockRead(GameFile, Course, 1);
    for i := 1 to 25 do
    begin
      if (i < 20) and (Course[i + 6] = 0) and not portAnnounced then
      begin
        PrintLeft('Port ahead, captain!');
        portAnnounced := True
      end;
      if Course[i] > 0 then
      begin
        case Course[i] of
          BoatNorth:
            Player.WorldY := Player.WorldY - 1;
          BoatEast:
            Player.WorldX := Player.WorldX + 1;
          BoatWest:
            Player.WorldX := Player.WorldX - 1;
          BoatSouth:
            Player.WorldY := Player.WorldY + 1
        end;
        UpdateVisibility(Player.WorldX, Player.WorldY);
        DrawOutdoorTerrain(Player.WorldX, Player.WorldY)
      end
    end;
    { A full course continues in the next boat record. }
    if Course[25] > 0 then
      RouteRecord := RouteRecord + 1
  until Course[25] = 0;
  PrintLeft('There you go, sir.');
  Close(GameFile);
  WorldMap^[Player.WorldX, Player.WorldY] := 16;
  Player.WorldX := destX;
  Player.WorldY := destY;
  PutImage(114, 57, PlayerImage^, 0);
  UpdateVisibility(Player.WorldX, Player.WorldY);
  DrawOutdoorTerrain(Player.WorldX, Player.WorldY)
end;

procedure RestAtInn;
var
  turn, turns: Byte;
  unused: Byte;
begin
  turn := 1;
  turns := Random(3) + 3;
  ViewY := LocalY - 3;
  ViewX := LocalX - 3;
  if Player.Effect <> WizardEye then
    UpdateVisibility(LocalX, LocalY);
  RedrawAfterMovement(4);
  DrawTerrain(LocalX, LocalY);
  PrintLeft('Zzzzzz...');
  FadePalette(FadeOut);
  repeat
    if Player.Health < Player.MaximumHealth then
    begin
      Player.Health := Player.Health + 8 + Random(6);
      if Player.Health > Player.MaximumHealth then
        Player.Health := Player.MaximumHealth
    end;
    if Player.Mana < Player.MaximumMana then
    begin
      Player.Mana := Player.Mana + 8 + Random(3);
      if Player.Mana > Player.MaximumMana then
        Player.Mana := Player.MaximumMana
    end;
    turn := turn + 1;
    AnimateTerrain(1);
    DrawEntities(1);
    AnimateTerrain(2);
    DrawEntities(2);
    Delay(100)
  until turn >= turns;
  FadePalette(FadeIn);
  PrintLeft('Boy, do you feel better!');
  if Player.Effect <> NoEffect then
  begin
    PrintLeft('Your misc. spell wore out while you slept.');
    ResetStatusEffects
  end;
  UpdateStats(2)
end;

procedure PositionSkill(index: Byte);
begin
  case index of
    0:
      MoveTo(520, 40);
    1:
      MoveTo(397, 60);
    2:
      MoveTo(397, 70);
    3:
      MoveTo(397, 80);
    4:
      MoveTo(397, 90);
    5:
      MoveTo(397, 100);
    6:
      MoveTo(602, 60);
    7:
      MoveTo(602, 70);
    8:
      MoveTo(602, 80);
    9:
      MoveTo(602, 90);
  end
end;

type
  TSkillFlags = array[1..9] of Byte;

procedure DistributeTraining(Trainable: TSkillFlags);
var
  i, j, unused, points: Byte;
  value: string[5];
  OldSkills: array[1..9] of Byte;
  key: Char;
begin
  for i := 1 to 9 do
    OldSkills[i] := Player.Abilities.SkillScores[i];
  for j := 1 to 9 do
    if Trainable[j] = 1 then
    begin
      PositionSkill(j);
      Str(Player.Abilities.SkillScores[j], value);
      OutText(value)
    end;
  if Player.Race > 4 then
    points := 60
  else
    points := 45;
  i := 0;
  for j := 1 to 9 do
    if Trainable[j] <> 0 then
      i := i + (100 - Player.Abilities.SkillScores[j]);
  if (i < 45) and (Player.Race < 5) then
    points := i;
  if (i < 60) and (Player.Race > 4) then
    points := i;
  i := 1;
  repeat
    Str(points, value);
    PositionSkill(0);
    OutText(value);
    PositionSkill(i);
    Str(Player.Abilities.SkillScores[i], value);
    SetColor(15);
    OutText(value);
    SetColor(14);
    key := ReadKey;
    if (key = '+') and (Player.Abilities.SkillScores[i] < 100) and (points > 0) then
    begin
      SetColor(0);
      PositionSkill(i);
      OutText(value);
      Str(points, value);
      PositionSkill(0);
      OutText(value);
      Player.Abilities.SkillScores[i] := Player.Abilities.SkillScores[i] + 1;
      if i in [1..4] then
        Player.Abilities.AttributeSkillScores[i] := Player.Abilities.AttributeSkillScores[i] + 1;
      points := points - 1;
      SetColor(14)
    end;
    if (key = '-') and (Player.Abilities.SkillScores[i] > OldSkills[i]) then
    begin
      SetColor(0);
      PositionSkill(i);
      OutText(value);
      Str(points, value);
      PositionSkill(0);
      OutText(value);
      Player.Abilities.SkillScores[i] := Player.Abilities.SkillScores[i] - 1;
      if i in [1..4] then
        Player.Abilities.AttributeSkillScores[i] := Player.Abilities.AttributeSkillScores[i] - 1;
      points := points + 1;
      SetColor(14)
    end;
    if key = #13 then
    begin
      PositionSkill(i);
      Str(Player.Abilities.SkillScores[i], value);
      SetColor(14);
      OutText(value);
      repeat
        i := i + 1;
        if i = 10 then
          i := 1
      until Trainable[i] = 1
    end
  until (points = 0) and (key = #13)
end;

procedure RaiseRandomAttribute;
var
  Attribute: Byte;
  done: Boolean;
begin
  if not ((Player.Abilities.Attributes[1] = 20) and (Player.Abilities.Attributes[2] = 20)
    and (Player.Abilities.Attributes[3] = 20) and (Player.Abilities.Attributes[4] = 20)
    and (Player.Abilities.Attributes[5] = 20) and (Player.Abilities.Attributes[6] = 20)) then
  begin
    done := False;
    repeat
      Attribute := Random(6) + 1;
      if Player.Abilities.Attributes[Attribute] < 20 then
      begin
        Player.Abilities.Attributes[Attribute] := Player.Abilities.Attributes[Attribute] + 1;
        case Attribute of
          1:
            PrintLeft('Physical Strength Raised.');
          2:
            PrintLeft('Mental Strength Raised.');
          3:
            PrintLeft('Dexterity Raised.');
          4:
            PrintLeft('Constitution Raised.');
          5:
            PrintLeft('Charisma Raised.');
          6:
            PrintLeft('Luck Raised.');
        end;
        done := True
      end
    until done
  end
end;

procedure TrainSkills(trainer: PInteractionRecord);
var
  RequiredExperience, price: Integer;
  key: Char;
  value: string[5];
  Trainable: TSkillFlags;
  i, j, k: Byte;
  buffer: Pointer;
  size: SizeUInt;
  cost: Real;
begin
  case Player.Level of
    1:
      RequiredExperience := 300;
    2:
      RequiredExperience := 900;
    3:
      RequiredExperience := 1800;
    4:
      RequiredExperience := 2900;
    5:
      RequiredExperience := 4200;
    6:
      RequiredExperience := 5600;
    7:
      RequiredExperience := 7200;
    8:
      RequiredExperience := 9000;
    9:
      RequiredExperience := 11000;
    10:
      RequiredExperience := 13500;
    11:
      RequiredExperience := 16500;
    12:
      RequiredExperience := 20000;
    13:
      RequiredExperience := 24000;
    14:
      RequiredExperience := 28000;
    else
      RequiredExperience := 0
  end;
  if (RequiredExperience > 0) and (RequiredExperience <= Player.Experience) then
  begin
    for i := 1 to 9 do
      Trainable[i] := 0;
    value := trainer^.First[5];
    Val(value, i, price);
    for j := 0 to i - 1 do
    begin
      value := trainer^.First[j * 2 + 7];
      Val(value, k, price);
      Trainable[k] := 1
    end;
    size := ImageSize(280, 40, 610, 116);
    GetMem(buffer, size);
    GetImage(280, 40, 610, 116, buffer^);
    PutImage(280, 40, buffer^, 1);
    FreeMem(buffer, size);
    SetColor(14);
    OutTextXY(280, 40, 'Skill points to distribute :');
    OutTextXY(280, 60, 'F. Attack    :');
    OutTextXY(280, 70, 'F. Defense   :');
    OutTextXY(280, 80, 'M. Offensive :');
    OutTextXY(280, 90, 'M. Defensive :');
    OutTextXY(280, 100, 'M. Miscell. :');
    OutTextXY(460, 60, 'T. Lock Picking :');
    OutTextXY(460, 70, 'T. Climbing     :');
    OutTextXY(460, 80, 'T. Stealing     :');
    OutTextXY(460, 90, 'T. Perception   :');
    for j := 1 to 9 do
      if Trainable[j] = 1 then
      begin
        PositionSkill(j);
        OutText('Yes')
      end
      else
      begin
        PositionSkill(j);
        OutText('No')
      end;
    PrintLeft('I can train you in these areas...');
    price := RequiredExperience div (Player.Level + 8);
    cost := price - price * ((Player.Abilities.Attributes[5] - 10) / 100);
    price := Round(cost);
    Str(price, value);
    PrintLeft('for only ' + value + ' gold pieces. Ok?');
    key := ReadKey;
    if key = #0 then
      key := ReadKey;
    if (Player.Gold < price) and (key in ['Y', 'y']) then
    begin
      PrintLeft('Maybe another time when you have the gold.');
      key := 'N'
    end;
    if key in ['Y', 'y'] then
    begin
      Player.Gold := Player.Gold - price;
      SetColor(0);
      for j := 1 to 9 do
        if Trainable[j] = 1 then
        begin
          PositionSkill(j);
          OutText('Yes')
        end
        else
        begin
          PositionSkill(j);
          OutText('No')
        end;
      SetColor(14);
      DistributeTraining(Trainable);
      if (Player.Abilities.Attributes[4] - 10) div 2 > 0 then
        i := Random(4) + 5 + (Player.Abilities.Attributes[4] - 10) div 2
      else
        i := Random(4) + 5;
      Player.MaximumHealth := i + Player.MaximumHealth;
      Player.Health := i + Player.Health;
      j := 0;
      if Player.Abilities.Attributes[2] > 13 then
        j := (Player.Abilities.Attributes[2] - 13) div 2;
      i := Random(3) + 2;
      Player.MaximumMana := Player.MaximumMana + i + j;
      Player.Mana := Player.Mana + i + j;
      Player.Level := Player.Level + 1;
      j := Player.Level * 3 + (Player.Abilities.Attributes[4] - 10);
      k := Random(100) + 1;
      if k <= j then
        RaiseRandomAttribute;
      PrintLeft(trainer^.Second)
    end;
    size := ImageSize(280, 40, 626, 109);
    GetMem(buffer, size);
    GetImage(280, 40, 626, 109, buffer^);
    PutImage(280, 40, buffer^, 1);
    FreeMem(buffer, size);
    DrawStatsPanel
  end
  else
  begin
    Str(RequiredExperience, value);
    PrintLeft('You need ' + value + ' Ex. points to reach the next level.')
  end;
  if RequiredExperience = 0 then
    PrintLeft('You''re too powerful already.');
  if (Player.Equipment.Progress.Missions.ParchmentFound = 1)
    and (Player.Equipment.Progress.Missions.DalagashKnown = 1)
    and (Player.Equipment.Progress.Missions.MyronLeaderChallenged = 1)
    and (Player.Equipment.Progress.Missions.TalismanFound = 1)
    and (Player.Equipment.Progress.Missions.SageFound = 1) and (RequiredExperience = 0) then
    PrintLeft('Go kick the Vampyr''s butt and get it over with.')
end;

procedure VisitMerchant(person: PInteractionRecord);
var
  i, j, k, rating, bonus: Byte;
  condition: ShortInt;
  price, error: Integer;
  key: Char;
  name: TItemName;
  value, costString: string[4];
  RoomInPack, ServiceFound: Boolean;
  cost: Real;
begin
  RoomInPack := False;
  ServiceFound := False;
  if (Suspicion >= 0) or ((Player.Equipment.Progress.Missions.ParchmentFound <> 0)
    and (Player.Equipment.Progress.Missions.DalagashKnown <> 0)
    and (Player.Equipment.Progress.Claims.MyronRewarded = 0)) then
  begin
    if (person^.First[1] = 'P') and (person^.First[2] = 'U') then
    begin
      ServiceFound := True;
      PrintLeft('Good day, sir.  What would you like?');
      PrintLeft('');
      PrintLeft('1> Ale');
      PrintLeft('2> Bread');
      PrintLeft('3> Beer');
      PrintLeft('4> Mutton');
      PrintLeft('5> Wine');
      PrintLeft('6> Round of drinks');
      key := ReadKey;
      if key = #0 then
        key := ReadKey;
      if Player.Gold <= 0 then
      begin
        PrintLeft('You''ve got no cash!  Get out!');
      end
      else
        if key in ['1'..'6'] then
        begin
          if key in ['1'..'3'] then
            Player.Gold := Player.Gold - 1;
          if key = '4' then
            Player.Gold := Player.Gold - 4;
          if key = '5' then
            Player.Gold := Player.Gold - 5;
          if key = '6' then
            Player.Gold := Player.Gold - 10;
          i := 1;
          UpdateStats(i);
          if key in ['1'..'5'] then
          begin
            PrintLeft('<Belch!>  Not bad!');
          end;
          if key = person^.First[5] then
            PrintLeft(person^.Second);
          if key = '6' then
          begin
            Player.Equipment.Progress.Special.BoughtDrinks := 1;
            PrintLeft('"You are an okay guy..."');
          end
        end
        else
        begin
          PrintLeft('Consult your DOS manual about the number keys.');
        end
    end;
    if (person^.First[1] = 'I') and (person^.First[2] = 'N') then
    begin
      ServiceFound := True;
      PrintLeft(person^.Second);
      Val(person^.First[5], i, price);
      if i <= Player.Gold then
      begin
        Str(i, value);
        PrintLeft('A night of rest will cost you ' + value + ' gold pieces. Pay? [Y/N]');
        key := ReadKey;
        if key = #0 then
          key := ReadKey;
        if UpCase(key) <> 'Y' then
        begin
          PrintLeft('Get outta here, then!');
          Exit
        end;
        Player.Gold := Player.Gold - i;
        UpdateStats(1);
        Val(person^.First[7] + person^.First[8], i, price);
        LocalX := i;
        Val(person^.First[10] + person^.First[11], i, price);
        LocalY := i;
        name := person^.First[13] + person^.First[14];
        Val(name, i, price);
        name := person^.First[16] + person^.First[17];
        Val(name, j, price);
        LocalMap^[i, j] := 14;
        RestAtInn
      end
      else
      begin
        PrintLeft('No gold, no nap.');
      end
    end;
    if (person^.First[1] = 'W') and (person^.First[2] = 'P') then
    begin
      ServiceFound := True;
      PrintLeft('Good day, Sir.  Would you like to (B)uy or (S)ell?');
      key := ReadKey;
      if key = #0 then
        key := ReadKey;
      if key in ['B', 'b'] then
      begin
        name := person^.First[5] + person^.First[6];
        Val(name, i, price);
        for j := 0 to i - 1 do
        begin
          value := person^.First[j * 3 + 8] + person^.First[j * 3 + 9];
          Val(value, k, price);
          DescribeWeapon(k, name, rating, bonus);
          WeaponValue(k, price);
          Str(price, costString);
          value := Chr(j + 65);
          PrintLeft(value + '> ' + name + '   ' + costString + ' gold pieces.');
        end;
        PrintLeft('Which item do you prefer?');
        i := 0;
        key := ReadKey;
        if key = #0 then
          key := ReadKey;
        case UpCase(key) of
          'A':
            i := 1;
          'B':
            i := 2;
          'C':
            i := 3;
          'D':
            i := 4;
          'E':
            i := 5;
          'F':
            i := 6;
          'G':
            i := 7;
          'H':
            i := 8;
          'I':
            i := 9;
          'J':
            i := 10;
          'K':
            i := 11;
          'L':
            i := 12;
          'M':
            i := 13;
          'N':
            i := 14;
          'O':
            i := 15;
          else
            begin
              PrintLeft('Get outta here, scum!');
            end
        end;
        name := person^.First[5] + person^.First[6];
        Val(name, j, price);
        if (i > 0) and (i <= j) then
        begin
          name := person^.First[(i - 1) * 3 + 8] + person^.First[(i - 1) * 3 + 9];
          Val(name, k, price);
          WeaponValue(k, price);
          if Player.Gold < price then
          begin
            PrintLeft('You don''t have enough gold to buy that.');
          end
          else
          begin
            j := 1;
            repeat
              if Player.Inventory.Backpack[j] = 0 then
                RoomInPack := True;
              j := j + 1
            until (j = 6) or (RoomInPack = True);
            if RoomInPack then
            begin
              Player.Gold := Player.Gold - price;
              UpdateStats(1);
              Player.Inventory.Backpack[j - 1] := k;
              WeaponRating(k, Player.Condition.SignedValues[j - 1]);
              PrintLeft(person^.Second)
            end
            else
            begin
              PrintLeft('You don''t have any room.');
            end
          end
        end
      end;
      if key in ['S', 's'] then
      begin
        for i := 1 to 5 do
        begin
          Str(i, value);
          DescribeWeapon(Player.Inventory.Backpack[i], name, j, k);
          if Player.Inventory.Backpack[i] = 0 then
            name := 'Nothing';
          PrintLeft(value + '> ' + name)
        end;
        key := ReadKey;
        if key = #0 then
          key := ReadKey;
        case key of
          '1':
            i := 1;
          '2':
            i := 2;
          '3':
            i := 3;
          '4':
            i := 4;
          '5':
            i := 5;
          else
            i := 0
        end;
        if (i <> 0) and (Player.Inventory.Backpack[i] <> 0) then
        begin
          WeaponValue(Player.Inventory.Backpack[i], price);
          WeaponRating(Player.Inventory.Backpack[i], condition);
          cost := price + price * ((Player.Condition.SignedValues[i] div 2 - condition div 4)) / 100;
          if cost < 0 then
            cost := 0;
          price := Round(cost);
          price := price div 2;
          Str(price, name);
          PrintLeft('I''ll give you ' + name + ' gold pieces for it, Ok?');
          key := ReadKey;
          if key = #0 then
            key := ReadKey;
          if key in ['Y', 'y'] then
          begin
            Player.Inventory.Backpack[i] := 0;
            Player.Condition.SignedValues[i] := 0;
            Player.Gold := Player.Gold + price;
            UpdateStats(1);
            PrintLeft('It has better be a good weapon.');
          end
          else
          begin
            PrintLeft('<Why you greedy little...>');
          end
        end
        else
        begin
          PrintLeft('Like I keep telling ya, LEARN TO USE THE NUMBER KEYS!');
        end
      end
    end;
    if (person^.First[1] = 'A') and (person^.First[2] = 'R') then
    begin
      ServiceFound := True;
      PrintLeft('Good day, Sir. Would you like to (B)uy or (S)ell?');
      key := ReadKey;
      if key = #0 then
        key := ReadKey;
      if key in ['B', 'b'] then
      begin
        if Player.Equipment.Armor <> 0 then
        begin
          PrintLeft('You are stilling wearing armor.  Sell it first? [Y/N]');
          key := ReadKey;
          if key = #0 then
            key := ReadKey;
          if UpCase(key) <> 'N' then
          begin
            PrintLeft('Pay attention next time, huh?');
            Exit
          end
          else
          begin
            PrintLeft('Ok... your choice...');
          end
        end;
        name := person^.First[5] + person^.First[6];
        Val(name, i, price);
        for j := 0 to i - 1 do
        begin
          value := person^.First[j * 3 + 8] + person^.First[j * 3 + 9];
          Val(value, k, price);
          DescribeArmor(k, name, rating);
          ArmorValue(k, price);
          Str(price, costString);
          value := Chr(j + 65);
          PrintLeft(value + '> ' + name + '   ' + costString + ' gold pieces.');
        end;
        PrintLeft('Which item do you prefer?');
        i := 0;
        key := ReadKey;
        if key = #0 then
          key := ReadKey;
        case UpCase(key) of
          'A':
            i := 1;
          'B':
            i := 2;
          'C':
            i := 3;
          'D':
            i := 4;
          'E':
            i := 5;
          'F':
            i := 6;
          'G':
            i := 7;
          'H':
            i := 8;
          'I':
            i := 9;
          'J':
            i := 10;
          'K':
            i := 11;
          'L':
            i := 12;
          'M':
            i := 13;
          'N':
            i := 14;
          'O':
            i := 15;
          else
            begin
              PrintLeft('Get outta here, scum!');
            end
        end;
        name := person^.First[5] + person^.First[6];
        Val(name, j, price);
        if (i > 0) and (i <= j) then
        begin
          name := person^.First[(i - 1) * 3 + 8] + person^.First[(i - 1) * 3 + 9];
          Val(name, k, price);
          ArmorValue(k, price);
          if Player.Gold < price then
          begin
            PrintLeft('You don''t have enough gold to buy that.');
          end
          else
          begin
            Player.Gold := Player.Gold - price;
            Player.Equipment.Armor := k;
            ArmorRating(k, Player.ArmorCondition);
            UpdateStats(2);
            PrintLeft(person^.Second)
          end
        end
      end;
      if key in ['S', 's'] then
      begin
        if Player.Equipment.Armor > 0 then
        begin
          ArmorValue(Player.Equipment.Armor, price);
          ArmorRating(Player.Equipment.Armor, condition);
          cost := price + price * ((Player.ArmorCondition div 2 - condition div 4)) / 100;
          if cost < 0 then
            cost := 0;
          price := Round(cost);
          price := price div 2 + Random(3) - 1;
          Str(price, name);
          PrintLeft('I''ll give you ' + name + ' gold pieces for your armor, Ok?');
          key := ReadKey;
          if key = #0 then
            key := ReadKey;
          if key in ['Y', 'y'] then
          begin
            Player.Equipment.Armor := 0;
            Player.ArmorCondition := 0;
            Player.Gold := Player.Gold + price;
            UpdateStats(2);
            PrintLeft('It has better be a good suit of armor.');
          end
          else
          begin
            PrintLeft('<Why you greedy little...>');
          end
        end
        else
        begin
          PrintLeft('Oh, you''re selling your body. That''s nice.');
        end
      end
    end;
    if (person^.First[1] = 'T') and (person^.First[2] = 'N') then
    begin
      ServiceFound := True;
      PrintLeft('Welcome to the transport.');
      PrintLeft('The trip will take you to ' + person^.Second + '.');
      value := person^.First[13] + person^.First[14] + person^.First[15] + person^.First[16];
      Val(value, price, error);
      PrintLeft('It will only cost you ' + value + ' gold pieces. Ok?');
      key := ReadKey;
      if key = #0 then
        key := ReadKey;
      if key in ['Y', 'y'] then
      begin
        if Player.Gold >= price then
        begin
          Player.Gold := Player.Gold - price;
          value := person^.First[5] + person^.First[6];
          Val(value, price, error);
          UpdateStats(1);
          Screen.Keys.AreaMode := WorldRegion;
          LoadRegion(WorldRegion);
          Sail(price)
        end
        else
        begin
          PrintLeft('Sorry. No gold, no trip.');
        end
      end
      else
      begin
        PrintLeft('Go drown in a sea.');
      end
    end;
    if (person^.First[1] = 'T') and (person^.First[2] = 'R') then
    begin
      ServiceFound := True;
      TrainSkills(person)
    end;
    if not ServiceFound then
    begin
      ServiceFound := True;
      PrintLeft(person^.First);
      PrintLeft(person^.First)
    end
  end
  else
  begin
    PrintLeft('GUARDS! Over here!');
  end
end;

procedure ShowEnding;
var
  i, j: Byte;
begin
  FreeWanderingGroups;
  LocalX := 22;
  LocalY := 9;
  if LocalMap = nil then
    GetMem(LocalMap, LocalMapBytes);
  PrintLeft('At the same time, the castle starts rumbling...');
  PrintLeft('The whole place is coming down!!!');
  PrintLeft('Retracing your steps, you managed to scramble');
  PrintLeft('out of the castle just in time.');
  AssignGameFile(GameFile, 'TheEnd.Map');
  Reset(GameFile, LocalMapBytes);
  CheckIO;
  Seek(GameFile, 0);
  BlockRead(GameFile, LocalMap^, 1);
  Close(GameFile);
  AssignGameFile(GameFile, 'TheEnd.con');
  Reset(GameFile, TileRecordBytes);
  LoadTerrainImages;
  AssignGameFile(GameFile, 'Endmon.con');
  Reset(GameFile, TileRecordBytes);
  LoadMonsterImages;
  for i := 0 to 19 do
    BlocksSight[i] := 0;
  BlocksSight[0] := 1;
  BlocksSight[5] := 1;
  BlocksSight[11] := 1;
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  Delay(1000);
  PutImage(114, 21, TileImages[12]^, 0);
  PutImage(114, 39, TileImages[13]^, 0);
  Delay(1000);
  PutImage(114, 21, TileImages[14]^, 0);
  PutImage(114, 39, TileImages[15]^, 0);
  Delay(1000);
  PutImage(114, 21, TileImages[16]^, 0);
  PutImage(114, 39, TileImages[17]^, 0);
  Delay(1000);
  PutImage(114, 21, TileImages[18]^, 0);
  PutImage(114, 39, TileImages[19]^, 0);
  Delay(1000);
  if Screen.Keys.SoundOn <> 0 then
    CrunchSound;
  PrintLeft('<CRRRRUUUUUNNNNNCCCCCCHHHHHH>');
  PrintLeft('All that''s left is a huge stack of rubble.');
  Delay(2000);
  for i := 1 to 7 do
    for j := 1 to 7 do
      Screen.VisibilityWithMargin[i, j] := 0;
  DrawTerrain(LocalX, LocalY);
  PrintLeft('You seem to be stuck on this island.  With nothing to do,');
  PrintLeft('you look around Calatiki.  A dramatic change seems to be');
  PrintLeft('taking place.  There are no more monsters running around');
  PrintLeft('trying to kill everything in sight.  The vibrant birds');
  PrintLeft('sing a song of peace under a bright blue sky.  Two serene');
  PrintLeft('days passed before you spotted a ship over the horizon.');
  PrintLeft('It''s heading for the island!');
  Delay(9000);
  PrintLeft('Aboard the ship, the captain tells you that he was sent');
  PrintLeft('by His Majesty to bring you back to the castle.');
  Delay(4000);
  PrintLeft('In the castle, you are given a very shiny suit of armor and a');
  PrintLeft('beautiful sword.  Afterwards, you are escorted to the throne room.');
  LoadPlayerImage(Player.Race + 11);
  Delay(4000);
  PutImage(114, 57, PlayerImage^, 0);
  LocalX := 8;
  LocalY := 7;
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 21, ItemImages[0]^, 0);
  PutImage(42, 39, ItemImages[1]^, 0);
  PutImage(42, 57, ItemImages[1]^, 0);
  PutImage(42, 75, ItemImages[1]^, 0);
  PutImage(42, 93, ItemImages[1]^, 0);
  PutImage(42, 111, ItemImages[1]^, 0);
  PutImage(186, 39, ItemImages[1]^, 0);
  PutImage(186, 57, ItemImages[1]^, 0);
  PutImage(186, 75, ItemImages[1]^, 0);
  PutImage(186, 93, ItemImages[1]^, 0);
  PutImage(186, 111, ItemImages[1]^, 0);
  PrintLeft(Player.Name + ', you have proven yourself to be a strong');
  PrintLeft('and courageous soul.  The whole world of Quilinor owes');
  PrintLeft('you a debt of gratitude.  To repay you for your service,');
  PrintLeft('I now pronounce you to be my castellan.');
  Delay(2000);
  PrintLeft('<Gasps, ooooo''s and ahhhh''s fill the hall>');
  Delay(6000);
  PrintLeft('<And then, a deafening round of applause>');
  Delay(3000);
  if Screen.Keys.SoundOn <> 0 then
    CrunchSound;
  PutImage(78, 75, ActorImages[10]^, 0);
  PutImage(150, 75, ActorImages[10]^, 0);
  Delay(2000);
  PutImage(78, 75, ItemImages[4]^, 0);
  PutImage(150, 75, ItemImages[5]^, 0);
  PrintLeft('Hey, dudes!  Starting the party without us?  C''mon, Tevin,');
  PrintLeft('you know better than that!');
  Delay(2000);
  PrintLeft('Tevin: "Arrrrrr... sorry, my lords... I don''t know what to say..."');
  Delay(1000);
  PrintLeft('Ohhh, doesn''t matter.  By the way, congrats, ' + Player.Name);
  PrintLeft('Thanks for getting rid of Vampyr for us!  It would had been');
  PrintLeft('such a pain to get out of Heaven and zoom down to Calatiki ourselves...');
  PrintLeft('Anyway... we''re off to our vacation!  Bye!');
  Delay(11000);
  for i := 1 to 7 do
    for j := 1 to 7 do
      Screen.VisibilityWithMargin[i, j] := 0;
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, BlankTileImage^, 0);
  PrintLeft('Somewhere on a big island...');
  LocalX := 31;
  LocalY := 8;
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(42, 39, ItemImages[10]^, 0);
  PutImage(78, 75, ItemImages[11]^, 0);
  PutImage(186, 39, ItemImages[9]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(6, 39, ItemImages[10]^, 0);
  PutImage(42, 75, ItemImages[11]^, 0);
  PutImage(150, 39, ItemImages[9]^, 0);
  PutImage(222, 75, ItemImages[12]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(6, 75, ItemImages[11]^, 0);
  PutImage(114, 39, ItemImages[9]^, 0);
  PutImage(186, 75, ItemImages[12]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(78, 39, ItemImages[9]^, 0);
  PutImage(150, 75, ItemImages[12]^, 0);
  PutImage(222, 57, ItemImages[7]^, 0);
  PutImage(222, 39, ItemImages[8]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(42, 39, ItemImages[9]^, 0);
  PutImage(114, 75, ItemImages[12]^, 0);
  PutImage(186, 57, ItemImages[7]^, 0);
  PutImage(186, 39, ItemImages[8]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(6, 39, ItemImages[9]^, 0);
  PutImage(78, 75, ItemImages[12]^, 0);
  PutImage(150, 57, ItemImages[7]^, 0);
  PutImage(222, 57, ItemImages[6]^, 0);
  PutImage(150, 39, ItemImages[8]^, 0);
  PutImage(222, 39, ItemImages[8]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(42, 75, ItemImages[12]^, 0);
  PutImage(114, 57, ItemImages[7]^, 0);
  PutImage(186, 57, ItemImages[6]^, 0);
  PutImage(114, 39, ItemImages[8]^, 0);
  PutImage(186, 39, ItemImages[8]^, 0);
  LocalX := LocalX + 1;
  Delay(1000);
  UpdateVisibility(LocalX, LocalY);
  DrawTerrain(LocalX, LocalY);
  PutImage(114, 57, TileImages[8]^, 0);
  PutImage(78, 57, ItemImages[7]^, 0);
  PutImage(150, 57, ItemImages[6]^, 0);
  PutImage(78, 39, ItemImages[8]^, 0);
  PutImage(150, 39, ItemImages[8]^, 0);
  PutImage(222, 57, ItemImages[9]^, 0);
  PrintLeft('Vic: "Ahhhhhh!!!  This is the life, isn''t it?"');
  Delay(3000);
  PutImage(78, 39, ItemImages[21]^, 0);
  PutImage(150, 39, ItemImages[21]^, 0);
  PrintLeft('Brian: "Yeah, sure is!"');
  Delay(3000);
  PutImage(78, 39, ItemImages[8]^, 0);
  PutImage(150, 39, ItemImages[8]^, 0);
  Delay(500);
  PutImage(78, 39, ItemImages[21]^, 0);
  PutImage(150, 39, ItemImages[21]^, 0);
  PrintLeft('Vic: "Zzzzzzzzz..."');
  PrintLeft('Brian: "Zzzzzzzzz..."');
  Delay(3000);
  PutImage(78, 39, ItemImages[8]^, 0);
  PutImage(150, 39, ItemImages[8]^, 0);
  Delay(3000);
  PutImage(78, 57, ItemImages[20]^, 0);
  PutImage(150, 57, ItemImages[19]^, 0);
  PrintLeft('Brian: "Vic, I think it''s time to get out of the sun."');
  Delay(500);
  PrintLeft('Vic: "Damn!  I knew I should''ve used a #15!!!"');
  Delay(2500);
  PrintLeft('');
  PrintLeft('                             THE END');
  PrintLeft('Hope you enjoyed playing this game.  Bye!!!');
  Player.WorldX := 43;
  Player.WorldY := 42;
  Player.Equipment.Progress.Claims.VampyrDefeated := 0;
  SavePlayer;
  repeat
  until KeyPressed;
end;
end.
