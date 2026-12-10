unit World;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}


interface

uses DosCompat, BGICompat, Globals, GameFiles;

type
  TMap50 = array[1..50, 1..50] of Byte;
  TMap100 = array[1..100, 1..100] of Byte;
  TEntity = Globals.TWanderingMonster;
  TMonster = Globals.TMapCharacter;

var
  BlocksSight: array[0..29] of Byte absolute Globals.BlocksSight;
  LocalMap: ^TMap50 absolute Globals.LocalMap;
  WorldMap: ^TMap100 absolute Globals.WorldMap;
  TileImages: array[0..19] of Pointer absolute Globals.TileImages;
  ActorImages: array[0..14] of Pointer absolute Globals.ActorImages;
  ItemImages: array[0..24] of Pointer absolute Globals.ItemImages;
  ShortEntities: array[0..3] of ^TEntity absolute Globals.ShortEntities;
  Encounters: array[0..24] of ^TMonster absolute Globals.Encounters;

procedure BuildVisibility;
procedure DrawEntities(Mode: Byte);
procedure DrawTerrain(var X, Y: Byte);
procedure DrawOutdoorTerrain(var X, Y: Byte);
procedure AnimateTerrain(Mode: Byte);
procedure UpdateVisibility(var X, Y: Byte);
procedure RedrawAfterMovement(Mode: Byte);

implementation

procedure BuildVisibility;
var
  I: Byte;
  NearbyVisibility: array[3..5, 3..5] of Byte;
begin
  for I := 1 to 7 do
  begin
    if Screen.Visibility[I, 1] = 0 then
      Screen.Visibility[I, 1] := 1;
    if Screen.Visibility[I, 7] = 0 then
      Screen.Visibility[I, 7] := 1;
    if Screen.Visibility[1, I] = 0 then
      Screen.Visibility[1, I] := 1;
    if Screen.Visibility[7, I] = 0 then
      Screen.Visibility[7, I] := 1;
  end;
  for I := 3 to 5 do
  begin
    NearbyVisibility[I, 3] := Screen.Visibility[I, 3];
    NearbyVisibility[I, 4] := Screen.Visibility[I, 4];
    NearbyVisibility[I, 5] := Screen.Visibility[I, 5];
    Screen.Visibility[I, 3] := 1;
    Screen.Visibility[I, 4] := 1;
    Screen.Visibility[I, 5] := 1;
  end;
  if NearbyVisibility[3, 3] = 0 then
  begin
    Screen.Visibility[2, 2] := 0;
    Screen.Visibility[3, 2] := 0;
    Screen.Visibility[2, 3] := 0;
  end;
  if NearbyVisibility[4, 3] = 0 then
  begin
    Screen.Visibility[4, 2] := 0;
  end;
  if NearbyVisibility[5, 3] = 0 then
  begin
    Screen.Visibility[6, 2] := 0;
    Screen.Visibility[5, 2] := 0;
    Screen.Visibility[6, 3] := 0;
  end;
  if NearbyVisibility[5, 4] = 0 then
  begin
    Screen.Visibility[6, 4] := 0;
  end;
  if NearbyVisibility[5, 5] = 0 then
  begin
    Screen.Visibility[6, 6] := 0;
    Screen.Visibility[6, 5] := 0;
    Screen.Visibility[5, 6] := 0;
  end;
  if NearbyVisibility[4, 5] = 0 then
  begin
    Screen.Visibility[4, 6] := 0;
  end;
  if NearbyVisibility[3, 5] = 0 then
  begin
    Screen.Visibility[2, 6] := 0;
    Screen.Visibility[2, 5] := 0;
    Screen.Visibility[3, 6] := 0;
  end;
  if NearbyVisibility[3, 4] = 0 then
  begin
    Screen.Visibility[2, 4] := 0;
  end;
  if Screen.Visibility[2, 2] = 0 then
  begin
    Screen.Visibility[1, 2] := 0;
    Screen.Visibility[1, 1] := 0;
    Screen.Visibility[2, 1] := 0;
    if NearbyVisibility[3, 3] = 1 then
    begin
      Screen.Visibility[2, 2] := 1;
    end;
  end;
  if Screen.Visibility[3, 2] = 0 then
  begin
    Screen.Visibility[2, 1] := 0;
    Screen.Visibility[3, 1] := 0;
    if NearbyVisibility[3, 3] = 1 then
    begin
      Screen.Visibility[3, 2] := 1;
    end;
  end;
  if Screen.Visibility[4, 2] = 0 then
  begin
    Screen.Visibility[4, 1] := 0;
    Screen.Visibility[3, 1] := 0;
    Screen.Visibility[5, 1] := 0;
    if NearbyVisibility[4, 3] = 1 then
    begin
      Screen.Visibility[4, 2] := 1;
    end;
  end;
  if Screen.Visibility[5, 2] = 0 then
  begin
    Screen.Visibility[5, 1] := 0;
    Screen.Visibility[6, 1] := 0;
    if NearbyVisibility[5, 3] = 1 then
    begin
      Screen.Visibility[5, 2] := 1;
    end;
  end;
  if Screen.Visibility[6, 2] = 0 then
  begin
    Screen.Visibility[6, 1] := 0;
    Screen.Visibility[7, 1] := 0;
    Screen.Visibility[7, 2] := 0;
    if NearbyVisibility[5, 3] = 1 then
    begin
      Screen.Visibility[6, 2] := 1;
    end;
  end;
  if Screen.Visibility[6, 3] = 0 then
  begin
    Screen.Visibility[7, 2] := 0;
    Screen.Visibility[7, 3] := 0;
    if NearbyVisibility[5, 3] = 1 then
    begin
      Screen.Visibility[6, 3] := 1;
    end;
  end;
  if Screen.Visibility[6, 4] = 0 then
  begin
    Screen.Visibility[7, 4] := 0;
    Screen.Visibility[7, 3] := 0;
    Screen.Visibility[7, 5] := 0;
    if NearbyVisibility[5, 4] = 1 then
    begin
      Screen.Visibility[6, 4] := 1;
    end;
  end;
  if Screen.Visibility[6, 5] = 0 then
  begin
    Screen.Visibility[7, 5] := 0;
    Screen.Visibility[7, 6] := 0;
    if NearbyVisibility[5, 5] = 1 then
    begin
      Screen.Visibility[6, 5] := 1;
    end;
  end;
  if Screen.Visibility[6, 6] = 0 then
  begin
    Screen.Visibility[7, 6] := 0;
    Screen.Visibility[7, 7] := 0;
    Screen.Visibility[6, 7] := 0;
    if NearbyVisibility[5, 5] = 1 then
    begin
      Screen.Visibility[6, 6] := 1;
    end;
  end;
  if Screen.Visibility[5, 6] = 0 then
  begin
    Screen.Visibility[5, 7] := 0;
    Screen.Visibility[6, 7] := 0;
    if NearbyVisibility[5, 5] = 1 then
    begin
      Screen.Visibility[5, 6] := 1;
    end;
  end;
  if Screen.Visibility[4, 6] = 0 then
  begin
    Screen.Visibility[4, 7] := 0;
    Screen.Visibility[3, 7] := 0;
    Screen.Visibility[5, 7] := 0;
    if NearbyVisibility[4, 5] = 1 then
    begin
      Screen.Visibility[4, 6] := 1;
    end;
  end;
  if Screen.Visibility[3, 6] = 0 then
  begin
    Screen.Visibility[3, 7] := 0;
    Screen.Visibility[2, 7] := 0;
    if NearbyVisibility[3, 5] = 1 then
    begin
      Screen.Visibility[3, 6] := 1;
    end;
  end;
  if Screen.Visibility[2, 6] = 0 then
  begin
    Screen.Visibility[1, 6] := 0;
    Screen.Visibility[1, 7] := 0;
    Screen.Visibility[2, 7] := 0;
    if NearbyVisibility[3, 5] = 1 then
    begin
      Screen.Visibility[2, 6] := 1;
    end;
  end;
  if Screen.Visibility[2, 5] = 0 then
  begin
    Screen.Visibility[1, 5] := 0;
    Screen.Visibility[1, 6] := 0;
    if NearbyVisibility[3, 5] = 1 then
    begin
      Screen.Visibility[2, 5] := 1;
    end;
  end;
  if Screen.Visibility[2, 4] = 0 then
  begin
    Screen.Visibility[1, 4] := 0;
    Screen.Visibility[1, 3] := 0;
    Screen.Visibility[1, 5] := 0;
    if NearbyVisibility[3, 4] = 1 then
    begin
      Screen.Visibility[2, 4] := 1;
    end;
  end;
  if Screen.Visibility[2, 3] = 0 then
  begin
    Screen.Visibility[1, 3] := 0;
    Screen.Visibility[1, 2] := 0;
    if NearbyVisibility[3, 3] = 1 then
    begin
      Screen.Visibility[2, 3] := 1;
    end;
  end;
end;

procedure DrawEntities(Mode: Byte);
var
  Slot: Byte;
begin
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
  if Screen.Keys.AreaMode in [WorldRegion, DungeonRegion] then
    for Slot := 1 to 3 do
      if ShortEntities[Slot] <> nil then
        if ShortEntities[Slot]^.X in [ViewX..ViewX + 6] then
          if ShortEntities[Slot]^.Y in [ViewY..ViewY + 6] then
            if Screen.Visibility[ShortEntities[Slot]^.X - ViewX + 1, ShortEntities[Slot]^.Y - ViewY + 1]
              = 1 then
            begin
              if Mode = 3 then
                Mode := 2
              else
                Delay(170);
              case Mode of
                1:
                  PutImage(6 + (ShortEntities[Slot]^.X - ViewX) * 36, 3 + (ShortEntities[Slot]^.Y - ViewY)
                    * 18, ItemImages[ShortEntities[Slot]^.Kind + 13]^, 0);
                2:
                  PutImage(6 + (ShortEntities[Slot]^.X - ViewX) * 36, 3 + (ShortEntities[Slot]^.Y - ViewY)
                    * 18, ItemImages[ShortEntities[Slot]^.Kind]^, 0);
              end;
            end;
  if Screen.Keys.AreaMode in [TownRegion, DungeonRegion, HeavenRegion] then
    for Slot := 0 to 24 do
      if Encounters[Slot] <> nil then
        if Encounters[Slot]^.X in [ViewX..ViewX + 6] then
          if Encounters[Slot]^.Y in [ViewY..ViewY + 6] then
            if Screen.Visibility[Encounters[Slot]^.X - ViewX + 1, Encounters[Slot]^.Y - ViewY + 1] = 1 then
            begin
              if Mode = 3 then
                Mode := 2
              else
                Delay(170);
              case Mode of
                1:
                  PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY) * 18,
                    ItemImages[Encounters[Slot]^.Kind + 13]^, 0);
                2:
                  PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY) * 18,
                    ItemImages[Encounters[Slot]^.Kind]^, 0);
              end;
            end;
end;

procedure DrawTerrain(var X, Y: Byte);
var
  TileX, TileY, FirstX, FirstY: Byte;
begin
  FirstX := X - 3;
  FirstY := Y - 3;
  for TileY := Y - 3 to Y + 3 do
    for TileX := X - 3 to X + 3 do
      if (TileX <> X) or (TileY <> Y) then
        case LocalMap^[TileX, TileY] of
          0..7:
            if Screen.Visibility[TileX - FirstX + 1, TileY - FirstY + 1] = 1 then
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, ActorImages[LocalMap^[TileX,
                TileY]]^, 0)
            else
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, BlankTileImage^, 0);
          8..27:
            if Screen.Visibility[TileX - FirstX + 1, TileY - FirstY + 1] = 1 then
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, TileImages[LocalMap^[TileX,
                TileY] - 8]^, 0)
            else
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, BlankTileImage^, 0);
          28:
            if Screen.Visibility[TileX - FirstX + 1, TileY - FirstY + 1] = 0 then
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, BlankTileImage^, 0);
        end;
end;

procedure DrawOutdoorTerrain(var X, Y: Byte);
var
  TileX, TileY, FirstX, FirstY: Byte;
begin
  FirstX := X - 3;
  FirstY := Y - 3;
  for TileY := Y - 3 to Y + 3 do
    for TileX := X - 3 to X + 3 do
      if (TileX <> X) or (TileY <> Y) then
        case WorldMap^[TileX, TileY] of
          0..6:
            if Screen.Visibility[TileX - FirstX + 1, TileY - FirstY + 1] = 1 then
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, ActorImages[WorldMap^[TileX,
                TileY]]^, 0)
            else
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, BlankTileImage^, 0);
          7..21:
            if Screen.Visibility[TileX - FirstX + 1, TileY - FirstY + 1] = 1 then
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, TileImages[WorldMap^[TileX,
                TileY] - 7]^, 0)
            else
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, BlankTileImage^, 0);
          28:
            if Screen.Visibility[TileX - FirstX + 1, TileY - FirstY + 1] = 0 then
              PutImage(6 + (TileX - FirstX) * 36, 3 + (TileY - FirstY) * 18, BlankTileImage^, 0);
        end;
end;

procedure AnimateTerrain(Mode: Byte);
var
  TileY, TileX: Byte;
begin
  case Screen.Keys.AreaMode of
    WorldRegion:
      for TileY := Player.WorldY - 3 to Player.WorldY + 3 do
        for TileX := Player.WorldX - 3 to Player.WorldX + 3 do
          if (TileY <> Player.WorldY) or (TileX <> Player.WorldX) then
            if Screen.Visibility[TileX - ViewX + 1, TileY - ViewY + 1] = 1 then
              case Mode of
                1:
                  begin
                    if WorldMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[WorldMap^[TileX, TileY] + 12]^, 0);
                    if WorldMap^[TileX, TileY] in [7..11] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18, TileImages[WorldMap^[TileX,
                        TileY] + 8]^, 0);
                  end;
                2:
                  begin
                    if WorldMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[WorldMap^[TileX, TileY]]^, 0);
                    if WorldMap^[TileX, TileY] in [7..11] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18, TileImages[WorldMap^[TileX,
                        TileY] - 7]^, 0);
                  end;
              end;
    HeavenRegion:
      for TileY := LocalY - 3 to LocalY + 3 do
        for TileX := LocalX - 3 to LocalX + 3 do
          if (TileY <> LocalY) or (TileX <> LocalX) then
            if Screen.Visibility[TileX - ViewX + 1, TileY - ViewY + 1] = 1 then
              case Mode of
                1:
                  begin
                    if LocalMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[LocalMap^[TileX, TileY] + 12]^, 0);
                    if LocalMap^[TileX, TileY] = 8 then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18, TileImages[19]^, 0);
                  end;
                2:
                  begin
                    if LocalMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[LocalMap^[TileX, TileY]]^, 0);
                    if LocalMap^[TileX, TileY] = 8 then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18, TileImages[0]^, 0);
                  end;
              end;
    TownRegion:
      for TileY := LocalY - 3 to LocalY + 3 do
        for TileX := LocalX - 3 to LocalX + 3 do
          if (TileY <> LocalY) or (TileX <> LocalX) then
            if Screen.Visibility[TileX - ViewX + 1, TileY - ViewY + 1] = 1 then
              case Mode of
                1:
                  begin
                    if LocalMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[LocalMap^[TileX, TileY] + 12]^, 0);
                  end;
                2:
                  begin
                    if LocalMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[LocalMap^[TileX, TileY]]^, 0);
                  end;
              end;
    DungeonRegion:
      for TileY := LocalY - 3 to LocalY + 3 do
        for TileX := LocalX - 3 to LocalX + 3 do
          if (TileY <> LocalY) or (TileX <> LocalX) then
            if Screen.Visibility[TileX - ViewX + 1, TileY - ViewY + 1] = 1 then
              case Mode of
                1:
                  begin
                    if LocalMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[LocalMap^[TileX, TileY] + 12]^, 0);
                    if LocalMap^[TileX, TileY] in [8, 9] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18, TileImages[LocalMap^[TileX,
                        TileY] + 10]^, 0);
                  end;
                2:
                  begin
                    if LocalMap^[TileX, TileY] in [0, 1] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18,
                        ActorImages[LocalMap^[TileX, TileY]]^, 0);
                    if LocalMap^[TileX, TileY] in [8, 9] then
                      PutImage(6 + (TileX - ViewX) * 36, 3 + (TileY - ViewY) * 18, TileImages[LocalMap^[TileX,
                        TileY] - 8]^, 0);
                  end;
              end;
  end;
end;

procedure UpdateVisibility(var X, Y: Byte);
var
  TileX, TileY: Byte;
begin
  case Screen.Keys.AreaMode of
    TownRegion, DungeonRegion, HeavenRegion:
      for TileY := Y - 3 to Y + 3 do
        for TileX := X - 3 to X + 3 do
          if BlocksSight[LocalMap^[TileX, TileY]] = 1 then
            Screen.Visibility[TileX - (X - 3) + 1, TileY - (Y - 3) + 1] := 0
          else
            Screen.Visibility[TileX - (X - 3) + 1, TileY - (Y - 3) + 1] := 1;
    WorldRegion:
      for TileY := Y - 3 to Y + 3 do
        for TileX := X - 3 to X + 3 do
          if BlocksSight[WorldMap^[TileX, TileY]] = 1 then
            Screen.Visibility[TileX - (X - 3) + 1, TileY - (Y - 3) + 1] := 0
          else
            Screen.Visibility[TileX - (X - 3) + 1, TileY - (Y - 3) + 1] := 1;
  end;
  BuildVisibility;
end;

procedure RedrawAfterMovement(Mode: Byte);
var
  Slot: Byte;
begin
  if Screen.Keys.AreaMode in [TownRegion, DungeonRegion, HeavenRegion] then
    for Slot := 0 to 24 do
      if Encounters[Slot] <> nil then
        if Encounters[Slot]^.X in [ViewX..ViewX + 6] then
          if Encounters[Slot]^.Y in [ViewY..ViewY + 6] then
            if Screen.Visibility[Encounters[Slot]^.X - ViewX + 1, Encounters[Slot]^.Y - ViewY + 1] = 1 then
            begin
              PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY) * 18,
                ItemImages[Encounters[Slot]^.Kind]^, 0);
              case Mode of
                2:
                  if (Encounters[Slot]^.Y - ViewY < 6) and (LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y
                    + 1] <> 28) then
                  begin
                    if LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y + 1] >= 8 then
                      PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY + 1)
                        * 18, TileImages[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y + 1] - 8]^, 0)
                    else
                      PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY + 1)
                        * 18, ActorImages[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y + 1]]^, 0);
                  end;
                8:
                  if (Encounters[Slot]^.Y - ViewY > 0) and (LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y
                    - 1] <> 28) then
                  begin
                    if LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y - 1] >= 8 then
                      PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY - 1)
                        * 18, TileImages[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y - 1] - 8]^, 0)
                    else
                      PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY - 1)
                        * 18, ActorImages[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y - 1]]^, 0);
                  end;
                4:
                  if (Encounters[Slot]^.X - ViewX > 0) and (LocalMap^[Encounters[Slot]^.X - 1,
                    Encounters[Slot]^.Y] <> 28) then
                  begin
                    if LocalMap^[Encounters[Slot]^.X - 1, Encounters[Slot]^.Y] >= 8 then
                      PutImage(6 + (Encounters[Slot]^.X - ViewX - 1) * 36, 3 + (Encounters[Slot]^.Y - ViewY)
                        * 18, TileImages[LocalMap^[Encounters[Slot]^.X - 1, Encounters[Slot]^.Y] - 8]^, 0)
                    else
                      PutImage(6 + (Encounters[Slot]^.X - ViewX - 1) * 36, 3 + (Encounters[Slot]^.Y - ViewY)
                        * 18, ActorImages[LocalMap^[Encounters[Slot]^.X - 1, Encounters[Slot]^.Y]]^, 0);
                  end;
                6:
                  if (Encounters[Slot]^.X - ViewX < 6) and (LocalMap^[Encounters[Slot]^.X + 1,
                    Encounters[Slot]^.Y] <> 28) then
                  begin
                    if LocalMap^[Encounters[Slot]^.X + 1, Encounters[Slot]^.Y] >= 8 then
                      PutImage(6 + (Encounters[Slot]^.X - ViewX + 1) * 36, 3 + (Encounters[Slot]^.Y - ViewY)
                        * 18, TileImages[LocalMap^[Encounters[Slot]^.X + 1, Encounters[Slot]^.Y] - 8]^, 0)
                    else
                      PutImage(6 + (Encounters[Slot]^.X - ViewX + 1) * 36, 3 + (Encounters[Slot]^.Y - ViewY)
                        * 18, ActorImages[LocalMap^[Encounters[Slot]^.X + 1, Encounters[Slot]^.Y]]^, 0);
                  end;
                  else
                    if ((Encounters[Slot]^.X - ViewX < 6) and (Encounters[Slot]^.X - ViewX > 0)
                      and (LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] <> 28))
                      or ((Encounters[Slot]^.Y - ViewY < 6) and (Encounters[Slot]^.Y - ViewY > 0)
                      and (LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] <> 28)) then
                    begin
                      if LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] >= 8 then
                        PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY)
                          * 18, TileImages[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y] - 8]^, 0)
                      else
                        PutImage(6 + (Encounters[Slot]^.X - ViewX) * 36, 3 + (Encounters[Slot]^.Y - ViewY)
                          * 18, ActorImages[LocalMap^[Encounters[Slot]^.X, Encounters[Slot]^.Y]]^, 0);
                    end;
              end;
            end;
  if Screen.Keys.AreaMode = DungeonRegion then
    for Slot := 1 to 3 do
      if ShortEntities[Slot] <> nil then
        if ShortEntities[Slot]^.X in [ViewX..ViewX + 6] then
          if ShortEntities[Slot]^.Y in [ViewY..ViewY + 6] then
            if Screen.Visibility[ShortEntities[Slot]^.X - ViewX + 1, ShortEntities[Slot]^.Y - ViewY + 1]
              = 1 then
              PutImage(6 + (ShortEntities[Slot]^.X - ViewX) * 36, 3 + (ShortEntities[Slot]^.Y - ViewY) * 18,
                ItemImages[ShortEntities[Slot]^.Kind]^, 0);
end;
end.
