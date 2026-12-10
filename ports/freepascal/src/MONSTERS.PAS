unit Monsters;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}


interface

uses Combat, Globals, GameFiles;

type
  TWanderingMonster = Globals.TWanderingMonster;
  TMapCharacter = Globals.TMapCharacter;
  PWanderingMonster = ^TWanderingMonster;
  PMapCharacter = ^TMapCharacter;
  TMap50 = array[1..50, 1..50] of Byte;
  TMap100 = array[1..100, 1..100] of Byte;

var
  LocalMap: ^TMap50 absolute Globals.LocalMap;
  WorldMap: ^TMap100 absolute Globals.WorldMap;
  BlocksMovement: array[0..29] of Byte absolute Globals.BlocksMovement;
  ShortEntities: array[0..3] of PWanderingMonster absolute Globals.ShortEntities;
  Encounters: array[0..24] of PMapCharacter absolute Globals.Encounters;

procedure AlertMonsters;
procedure SpawnEncounters;
procedure MoveEncounters;

implementation

procedure AlertMonsters;
var
  Slot: Byte;
begin
  Suspicion := - 124;
  for Slot := 0 to 24 do
    if Encounters[Slot] <> nil then
      case Screen.Keys.AreaMode of
        TownRegion:
          if Encounters[Slot]^.Kind = 2 then
            Encounters[Slot]^.State := 1;
        HeavenRegion:
          if Encounters[Slot]^.Kind = 4 then
            Encounters[Slot]^.State := 1;
      end;
end;

procedure SpawnEncounters;
var
  NewMonster: PWanderingMonster;
  Roll: Byte;
  StrengthModifier: ShortInt;
  RetreatChance: Real;
  Direction, StartDirection: Byte;
begin
  if Screen.Keys.AreaMode = WorldRegion then
  begin
    StrengthModifier := 0;
    if (ShortEntities[1] = nil) or (ShortEntities[2] = nil) or (ShortEntities[3] = nil) then
    begin
      Roll := Random(90) + 1;
      Direction := 27;
      case WorldMap^[Player.WorldX, Player.WorldY] of
        3:
          Direction := 33;
        14:
          Direction := 38;
        15:
          Direction := 44;
        21:
          Direction := 23;
      end;
      if Roll < Direction then
      begin
        New(NewMonster);
        NewMonster^.Kind := Random(13);
        if Player.Abilities.Strength > 12 then
          StrengthModifier := Player.Abilities.Strength - 12;
        if Player.Abilities.Strength < 6 then
          StrengthModifier := Player.Abilities.Strength - 6;
        RetreatChance := Player.Level * 3 + StrengthModifier - Player.Gold div 500;
        Roll := Random(100) + 1;
        if Roll <= RetreatChance then
          NewMonster^.State := 2
        else
          NewMonster^.State := 1;
        NewMonster^.MemberCount := Random(EnemyTemplates[NewMonster^.Kind].MaxGroup) + 1;
        Direction := 0;
        Roll := Random(8) + 1;
        StartDirection := Roll;
        repeat
          case Roll of
            1:
              if Player.WorldX > 10 then
                if BlocksMovement[WorldMap^[Player.WorldX - 10, Player.WorldY]] = 0 then
                  Direction := 1;
            2:
              if Player.WorldX < 100 then
                if BlocksMovement[WorldMap^[Player.WorldX + 10, Player.WorldY]] = 0 then
                  Direction := 2;
            3:
              if Player.WorldY > 10 then
                if BlocksMovement[WorldMap^[Player.WorldX, Player.WorldY - 10]] = 0 then
                  Direction := 3;
            4:
              if Player.WorldY < 90 then
                if BlocksMovement[WorldMap^[Player.WorldX, Player.WorldY + 10]] = 0 then
                  Direction := 4;
            5:
              if (Player.WorldX > 6) and (Player.WorldY < 94) then
                if BlocksMovement[WorldMap^[Player.WorldX - 6, Player.WorldY + 6]] = 0 then
                  Direction := 5;
            6:
              if (Player.WorldX < 114) and (Player.WorldY < 94) then
                if BlocksMovement[WorldMap^[Player.WorldX + 6, Player.WorldY + 6]] = 0 then
                  Direction := 6;
            7:
              if (Player.WorldX < 114) and (Player.WorldY > 6) then
                if BlocksMovement[WorldMap^[Player.WorldX + 6, Player.WorldY - 6]] = 0 then
                  Direction := 7;
            8:
              if (Player.WorldX > 6) and (Player.WorldY > 6) then
                if BlocksMovement[WorldMap^[Player.WorldX - 6, Player.WorldY - 6]] = 0 then
                  Direction := 8;
          end;
          if Direction = 0 then
            Roll := Roll + 1;
          if Roll = 9 then
            Roll := 1;
          if StartDirection = Roll then
            Direction := 9;
        until Direction > 0;
        case Direction of
          1:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX - 10, Player.WorldY];
              WorldMap^[Player.WorldX - 10, Player.WorldY] := 28;
              NewMonster^.X := Player.WorldX - 10;
              NewMonster^.Y := Player.WorldY;
            end;
          2:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX + 10, Player.WorldY];
              WorldMap^[Player.WorldX + 10, Player.WorldY] := 28;
              NewMonster^.X := Player.WorldX + 10;
              NewMonster^.Y := Player.WorldY;
            end;
          3:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX, Player.WorldY - 10];
              WorldMap^[Player.WorldX, Player.WorldY - 10] := 28;
              NewMonster^.Y := Player.WorldY - 10;
              NewMonster^.X := Player.WorldX;
            end;
          4:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX, Player.WorldY + 10];
              WorldMap^[Player.WorldX, Player.WorldY + 10] := 28;
              NewMonster^.X := Player.WorldX;
              NewMonster^.Y := Player.WorldY + 10;
            end;
          5:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX - 6, Player.WorldY + 6];
              WorldMap^[Player.WorldX - 6, Player.WorldY + 6] := 28;
              NewMonster^.X := Player.WorldX - 6;
              NewMonster^.Y := Player.WorldY + 6;
            end;
          6:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX + 6, Player.WorldY + 6];
              WorldMap^[Player.WorldX + 6, Player.WorldY + 6] := 28;
              NewMonster^.X := Player.WorldX + 6;
              NewMonster^.Y := Player.WorldY + 6;
            end;
          7:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX + 6, Player.WorldY - 6];
              WorldMap^[Player.WorldX + 6, Player.WorldY - 6] := 28;
              NewMonster^.X := Player.WorldX + 6;
              NewMonster^.Y := Player.WorldY - 6;
            end;
          8:
            begin
              NewMonster^.OldTile := WorldMap^[Player.WorldX - 6, Player.WorldY - 6];
              WorldMap^[Player.WorldX - 6, Player.WorldY - 6] := 28;
              NewMonster^.X := Player.WorldX - 6;
              NewMonster^.Y := Player.WorldY - 6;
            end;
        end;
        if Direction < 9 then
        begin
          Direction := 1;
          repeat
            if ShortEntities[Direction] = nil then
            begin
              ShortEntities[Direction] := NewMonster;
              Direction := 3;
            end;
            Direction := Direction + 1;
          until Direction = 4;
        end
        else
          Dispose(NewMonster);
      end;
    end;
  end;
  if Screen.Keys.AreaMode = DungeonRegion then
    if Random(100) + 1 < 22 then
      if (ShortEntities[1] = nil) or (ShortEntities[2] = nil) or (ShortEntities[3] = nil) then
      begin
        Direction := 0;
        New(NewMonster);
        if (Player.WorldX in [60, 61]) and (Player.WorldY = 58) then
        begin
          Roll := Random(100) + 1;
          Direction := 1;
          if Roll < 71 then
            NewMonster^.Kind := 9
          else
            NewMonster^.Kind := Random(9);
        end;
        if (Player.WorldX in [21, 22]) and (Player.WorldY = 18) then
        begin
          Roll := Random(100) + 1;
          Direction := 1;
          if Roll < 51 then
            NewMonster^.Kind := Random(2)
          else
            NewMonster^.Kind := Random(3) + 3;
        end;
        if (Player.WorldX = 98) and (Player.WorldY in [93, 94]) then
        begin
          Roll := Random(10) + 1;
          Direction := 1;
          case Roll of
            1..3:
              NewMonster^.Kind := 0;
            4..7:
              NewMonster^.Kind := 6;
            8, 9:
              NewMonster^.Kind := 3;
            10:
              NewMonster^.Kind := 7;
          end;
        end;
        if Direction = 0 then
          NewMonster^.Kind := Random(11) + 1;
        NewMonster^.State := 1;
        NewMonster^.MemberCount := Random(EnemyTemplates[NewMonster^.Kind].MaxGroup) + 1;
        Direction := 0;
        Roll := Random(8) + 1;
        StartDirection := Roll;
        repeat
          case Roll of
            1:
              if BlocksMovement[LocalMap^[LocalX - 2, LocalY]] = 0 then
                Direction := 1;
            2:
              if BlocksMovement[LocalMap^[LocalX + 2, LocalY]] = 0 then
                Direction := 2;
            3:
              if BlocksMovement[LocalMap^[LocalX, LocalY - 2]] = 0 then
                Direction := 3;
            4:
              if BlocksMovement[LocalMap^[LocalX, LocalY + 2]] = 0 then
                Direction := 4;
            5:
              if BlocksMovement[LocalMap^[LocalX - 2, LocalY + 2]] = 0 then
                Direction := 5;
            6:
              if BlocksMovement[LocalMap^[LocalX + 2, LocalY + 2]] = 0 then
                Direction := 6;
            7:
              if BlocksMovement[LocalMap^[LocalX + 2, LocalY - 2]] = 0 then
                Direction := 7;
            8:
              if BlocksMovement[LocalMap^[LocalX - 2, LocalY - 2]] = 0 then
                Direction := 8;
          end;
          if Direction = 0 then
            Roll := Roll + 1;
          if Roll = 9 then
            Roll := 1;
          if StartDirection = Roll then
            Direction := 9;
        until Direction > 0;
        case Direction of
          1:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX - 2, LocalY];
              LocalMap^[LocalX - 2, LocalY] := 28;
              NewMonster^.X := LocalX - 2;
              NewMonster^.Y := LocalY;
            end;
          2:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX + 2, LocalY];
              LocalMap^[LocalX + 2, LocalY] := 28;
              NewMonster^.X := LocalX + 2;
              NewMonster^.Y := LocalY;
            end;
          3:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX, LocalY - 2];
              LocalMap^[LocalX, LocalY - 2] := 28;
              NewMonster^.Y := LocalY - 2;
              NewMonster^.X := LocalX;
            end;
          4:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX, LocalY + 2];
              LocalMap^[LocalX, LocalY + 2] := 28;
              NewMonster^.X := LocalX;
              NewMonster^.Y := LocalY + 2;
            end;
          5:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX - 2, LocalY + 2];
              LocalMap^[LocalX - 2, LocalY + 2] := 28;
              NewMonster^.X := LocalX - 2;
              NewMonster^.Y := LocalY + 2;
            end;
          6:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX + 2, LocalY + 2];
              LocalMap^[LocalX + 2, LocalY + 2] := 28;
              NewMonster^.X := LocalX + 2;
              NewMonster^.Y := LocalY + 2;
            end;
          7:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX + 2, LocalY - 2];
              LocalMap^[LocalX + 2, LocalY - 2] := 28;
              NewMonster^.X := LocalX + 2;
              NewMonster^.Y := LocalY - 2;
            end;
          8:
            begin
              NewMonster^.OldTile := LocalMap^[LocalX - 2, LocalY - 2];
              LocalMap^[LocalX - 2, LocalY - 2] := 28;
              NewMonster^.X := LocalX - 2;
              NewMonster^.Y := LocalY - 2;
            end;
        end;
        if Direction < 9 then
        begin
          Direction := 1;
          repeat
            if ShortEntities[Direction] = nil then
            begin
              ShortEntities[Direction] := NewMonster;
              Direction := 3;
            end;
            Direction := Direction + 1;
          until Direction = 4;
        end
        else
          Dispose(NewMonster);
      end;
end;

procedure MoveEncounters;
label
  1, 2, 3;

var
  Slot, Direction, CombatResult: Byte;
  Adjacent: Boolean;
begin
  if Screen.Keys.AreaMode in [TownRegion, DungeonRegion, HeavenRegion] then
    for Slot := 0 to 24 do
      if Encounters[Slot] <> nil then
        if Player.Health > 0 then
        begin
          if Encounters[Slot]^.State = 5 then
          begin
            Direction := Random(4) + 1;
            case Direction of
              1:
                if BlocksMovement[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y - 1]] = 0 then
                  if not ((Encounters[Slot]^.X = LocalX) and (Encounters[Slot]^.Y - 1 = LocalY)) then
                  begin
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                    Encounters[Slot]^.Y := Encounters[Slot]^.Y - 1;
                    Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
                  end;
              2:
                if BlocksMovement[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y + 1]] = 0 then
                  if Encounters[Slot]^.Y < 47 then
                    if not ((Encounters[Slot]^.X = LocalX) and (Encounters[Slot]^.Y + 1 = LocalY)) then
                    begin
                      LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                      Encounters[Slot]^.Y := Encounters[Slot]^.Y + 1;
                      Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                      LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
                    end;
              3:
                if BlocksMovement[LocalMap^[Encounters[Slot]^.X - 1, Encounters[Slot]^.Y]] = 0 then
                  if not ((Encounters[Slot]^.X - 1 = LocalX) and (Encounters[Slot]^.Y = LocalY)) then
                  begin
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                    Encounters[Slot]^.X := Encounters[Slot]^.X - 1;
                    Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
                  end;
              4:
                if BlocksMovement[LocalMap^[Encounters[Slot]^.X + 1, Encounters[Slot]^.Y]] = 0 then
                  if not ((Encounters[Slot]^.X + 1 = LocalX) and (Encounters[Slot]^.Y = LocalY)) then
                  begin
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                    Encounters[Slot]^.X := Encounters[Slot]^.X + 1;
                    Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
                  end;
            end;
          end;
          if Encounters[Slot]^.State = 1 then
          begin
            Adjacent := AdjacentCharacter(Combat.PMapCharacter(Encounters[Slot]));
            CombatResult := CombatWon;
            if Adjacent = true then
            begin
              CombatResult := ResolveCombat(Encounters[Slot]^.Kind, Encounters[Slot]^.State,
                Encounters[Slot]^.MemberCount);
              case CombatResult of
                0:
                  begin
                    LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                    Dispose(Encounters[Slot]);
                    Encounters[Slot] := nil;
                    goto 1;
                  end;
                2, 3:
                  goto 1;
              end;
            end;
            if Encounters[Slot]^.X > LocalX then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X - 1, Encounters[Slot]^.Y]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.X := Encounters[Slot]^.X - 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
            if Encounters[Slot]^.X < LocalX then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X + 1, Encounters[Slot]^.Y]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.X := Encounters[Slot]^.X + 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
            if Encounters[Slot]^.Y > LocalY then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y - 1]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.Y := Encounters[Slot]^.Y - 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
            if Encounters[Slot]^.Y < LocalY then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y + 1]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.Y := Encounters[Slot]^.Y + 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
          end;
          1:
          if Encounters[Slot]^.State = 2 then
          begin
            if Encounters[Slot]^.X > LocalX then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X + 1, Encounters[Slot]^.Y]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.X := Encounters[Slot]^.X + 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
            if Encounters[Slot]^.X < LocalX then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X - 1, Encounters[Slot]^.Y]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.X := Encounters[Slot]^.X - 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
            if Encounters[Slot]^.Y > LocalY then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y + 1]] = 0 then
                if Encounters[Slot]^.Y < 47 then
                begin
                  LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                  Encounters[Slot]^.Y := Encounters[Slot]^.Y + 1;
                  Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                  LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
                end;
            if Encounters[Slot]^.Y < LocalY then
              if BlocksMovement[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y - 1]] = 0 then
              begin
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := Encounters[Slot]^.OldTile;
                Encounters[Slot]^.Y := Encounters[Slot]^.Y - 1;
                Encounters[Slot]^.OldTile := LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y];
                LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] := 28;
              end;
          end;
        end;
  if Screen.Keys.AreaMode = WorldRegion then
    for Slot := 1 to 3 do
      if ShortEntities[Slot] <> nil then
        if Player.Health > 0 then
        begin
          Adjacent := CheckOutdoorContact(Combat.PWanderingMonster(ShortEntities[Slot]));
          if ShortEntities[Slot]^.State = 1 then
          begin
            CombatResult := CombatWon;
            if Adjacent = true then
            begin
              CombatResult := ResolveCombat(ShortEntities[Slot]^.Kind, ShortEntities[Slot]^.State,
                ShortEntities[Slot]^.MemberCount);
              case CombatResult of
                0:
                  begin
                    WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                    Dispose(ShortEntities[Slot]);
                    ShortEntities[Slot] := nil;
                    goto 2;
                  end;
                2, 3:
                  goto 2;
              end;
            end;
            if ShortEntities[Slot]^.X > Player.WorldX then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X - 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X - 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.X < Player.WorldX then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X + 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X + 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y > Player.WorldY then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y - 1]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y - 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y < Player.WorldY then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y + 1]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y + 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
          end;
          2:
          if ShortEntities[Slot]^.State = 2 then
          begin
            if ShortEntities[Slot]^.X > Player.WorldX then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X + 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X + 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.X < Player.WorldX then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X - 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X - 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y > Player.WorldY then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y + 1]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y + 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y < Player.WorldY then
              if BlocksMovement[WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y - 1]] = 0 then
              begin
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y - 1;
                ShortEntities[Slot]^.OldTile := WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                WorldMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
          end;
        end;
  if Screen.Keys.AreaMode = DungeonRegion then
    for Slot := 1 to 3 do
      if ShortEntities[Slot] <> nil then
        if Player.Health > 0 then
        begin
          Adjacent := AdjacentMonster(Combat.PWanderingMonster(ShortEntities[Slot]));
          if ShortEntities[Slot]^.State = 1 then
          begin
            CombatResult := CombatWon;
            if Adjacent = true then
            begin
              CombatResult := ResolveCombat(ShortEntities[Slot]^.Kind, ShortEntities[Slot]^.State,
                ShortEntities[Slot]^.MemberCount);
              case CombatResult of
                0:
                  begin
                    LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                    Dispose(ShortEntities[Slot]);
                    ShortEntities[Slot] := nil;
                    goto 3;
                  end;
                2, 3:
                  goto 3;
              end;
            end;
            if ShortEntities[Slot]^.X > LocalX then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X - 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X - 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.X < LocalX then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X + 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X + 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y > LocalY then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y - 1]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y - 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y < LocalY then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y + 1]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y + 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
          end;
          3:
          if ShortEntities[Slot]^.State = 2 then
          begin
            if ShortEntities[Slot]^.X > LocalX then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X + 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X + 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.X < LocalX then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X - 1, ShortEntities[Slot]^.Y]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.X := ShortEntities[Slot]^.X - 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
            if ShortEntities[Slot]^.Y > LocalY then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y + 1]] = 0 then
                if ShortEntities[Slot]^.Y < 47 then
                begin
                  LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                  ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y + 1;
                  ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                  LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
                end;
            if ShortEntities[Slot]^.Y < LocalY then
              if BlocksMovement[LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y - 1]] = 0 then
              begin
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := ShortEntities[Slot]^.OldTile;
                ShortEntities[Slot]^.Y := ShortEntities[Slot]^.Y - 1;
                ShortEntities[Slot]^.OldTile := LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y];
                LocalMap^[ShortEntities[Slot]^.X, ShortEntities[Slot]^.Y] := 28;
              end;
          end;
        end;
end;
end.
