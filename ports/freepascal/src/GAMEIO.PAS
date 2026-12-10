unit GameIO;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}
{$I-}

interface

uses BGICompat, DosCompat, TextIO, Monsters, Combat, World, Music, Globals, GameFiles;

procedure LoadPlayer;
procedure LoadTerrainImages;
procedure LoadMonsterImages;
procedure LoadMonsterTypes;
procedure LoadPlayerImage(ImageIndex: Byte);
procedure FreeWanderingGroups;
procedure FreeEncounters;
procedure LoadEncounters(FirstRecord, LastRecord: Word);
procedure LoadRegion(region: Byte);
procedure LoadFloor;
procedure InitWorld;

type
  TShortRecord = Globals.TWanderingMonster;
  TEncounterRecord = Globals.TMapCharacter;
  TMap = array[1..50, 1..50] of Byte;

var
  BlocksMovement: array[0..29] of Byte absolute Globals.BlocksMovement;
  BlocksSight: array[0..29] of Byte absolute Globals.BlocksSight;
  ActorImages: array[0..14] of Pointer absolute Globals.ActorImages;
  LocalMap: ^TMap absolute Globals.LocalMap;
  TileImages: array[0..19] of Pointer absolute Globals.TileImages;
  ItemImages: array[0..25] of Pointer absolute Globals.ItemImages;
  ImagePixels: array[1..18, 1..18] of Byte absolute Globals.ImagePixels;
  ShortEntities: array[0..3] of ^TShortRecord absolute Globals.ShortEntities;
  Encounters: array[0..24] of ^TEncounterRecord absolute Globals.Encounters;

implementation

procedure LoadPlayer;
begin
  ValidatePlayerSave;
  AssignGameFile(GameFile, 'player.sav');
  Reset(GameFile, PlayerRecordBytes);
  if IOResult = 2 then
  begin
    ClearDevice;
    SetColor(12);
    OutTextXY(0, 0, 'PLAYER.SAV not found!');
    OutTextXY(0, 9, 'CREATE a character first!');
    Delay(2400);
    CloseGraph;
    Halt(0)
  end
  else
    CheckIO;
  BlockRead(GameFile, Player, 1);
  Close(GameFile)
end;

procedure LoadTerrainImages;
var
  y, x: Byte;
begin
  CheckIO;
  SetActivePage(3);
  for ImageIndex := 0 to 19 do
  begin
    Seek(GameFile, ImageIndex);
    BlockRead(GameFile, ImagePixels, 1);
    for x := 1 to 18 do
      for y := 1 to 18 do
        if ImagePixels[y, x] <> 0 then
        begin
          PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
          PutPixel(y * 2, x, ImagePixels[y, x])
        end;
    GetImage(1, 1, 36, 18, TileImages[ImageIndex]^);
    PutImage(1, 1, TileImages[ImageIndex]^, 1)
  end;
  Close(GameFile);
  SetActivePage(0)
end;

procedure LoadMonsterImages;
var
  y, x: Byte;
begin
  CheckIO;
  SetActivePage(3);
  for ImageIndex := 0 to 25 do
  begin
    Seek(GameFile, ImageIndex);
    BlockRead(GameFile, ImagePixels, 1);
    for x := 1 to 18 do
      for y := 1 to 18 do
        if ImagePixels[y, x] <> 0 then
        begin
          PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
          PutPixel(y * 2, x, ImagePixels[y, x])
        end;
    GetImage(1, 1, 36, 18, ItemImages[ImageIndex]^);
    PutImage(1, 1, ItemImages[ImageIndex]^, 1)
  end;
  Close(GameFile);
  SetActivePage(0)
end;

procedure LoadMonsterTypes;
var
  i: Byte;
begin
  CheckIO;
  for i := 0 to 12 do
  begin
    Seek(GameFile, i);
    BlockRead(GameFile, EnemyTemplates[i], 1)
  end;
  Close(GameFile)
end;

procedure LoadPlayerImage(ImageIndex: Byte);
var
  y, x: Byte;
begin
  SetActivePage(3);
  AssignGameFile(GameFile, 'player.con');
  Reset(GameFile, TileRecordBytes);
  CheckIO;
  Seek(GameFile, ImageIndex);
  BlockRead(GameFile, ImagePixels, 1);
  for x := 1 to 18 do
    for y := 1 to 18 do
      if ImagePixels[y, x] <> 0 then
      begin
        PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
        PutPixel(y * 2, x, ImagePixels[y, x])
      end;
  GetImage(1, 1, 36, 18, PlayerImage^);
  PutImage(1, 1, PlayerImage^, 1);
  Close(GameFile);
  SetActivePage(0)
end;

procedure FreeWanderingGroups;
var
  i: Byte;
begin
  for i := 1 to 3 do
    if ShortEntities[i] <> nil then
    begin
      FreeMem(ShortEntities[i], 6);
      ShortEntities[i] := nil
    end
end;

procedure FreeEncounters;
var
  i: Byte;
begin
  for i := 0 to 24 do
    if Encounters[i] <> nil then
    begin
      FreeMem(Encounters[i], MapCharacterBytes);
      Encounters[i] := nil
    end
end;

procedure LoadEncounters(FirstRecord, LastRecord: Word);
var
  i: Integer;
begin
  AssignGameFile(GameFile, 'enconter.set');
  Reset(GameFile, EncounterRecordBytes);
  CheckIO;
  for i := FirstRecord to LastRecord do
  begin
    GetMem(Encounters[i - FirstRecord], MapCharacterBytes);
    Seek(GameFile, i);
    BlockRead(GameFile, Encounters[i - FirstRecord]^, 1);
    Encounters[i - FirstRecord]^.oldTile := LocalMap^[Encounters[i - FirstRecord]^.X, Encounters[i
      - FirstRecord]^.Y];
    LocalMap^[Encounters[i - FirstRecord]^.X, Encounters[i - FirstRecord]^.Y] := 28
  end;
  Close(GameFile)
end;

procedure LoadRegion(region: Byte);
var
  i: Byte;
begin
  for i := 7 to 27 do
  begin
    BlocksMovement[i] := 0;
    BlocksSight[i] := 0
  end;
  case region of
    WorldRegion:
      begin
        SignAreaIndex := 0;
        AreaTreasureClass := 1;
        Player.Equipment.Progress.Special.BoughtDrinks := 0;
        PrintLeft('Returning to Quilinor...');
        FreeWanderingGroups;
        FreeEncounters;
        if LocalMap <> nil then
          FreeMem(LocalMap, LocalMapBytes);
        LocalMap := nil;
        if WorldMap = nil then
          GetMem(WorldMap, WorldMapBytes);
        AssignGameFile(GameFile, 'world.map');
        Reset(GameFile, WorldMapBytes);
        CheckIO;
        Seek(GameFile, 0);
        BlockRead(GameFile, WorldMap^, 1);
        Close(GameFile);
        AssignGameFile(GameFile, 'land.con');
        Reset(GameFile, TileRecordBytes);
        LoadTerrainImages;
        BlocksMovement[12] := 1;
        BlocksSight[12] := 1;
        BlocksSight[13] := 1;
        BlocksSight[15] := 1;
        AssignGameFile(GameFile, 'landmon.con');
        Reset(GameFile, TileRecordBytes);
        LoadMonsterImages;
        AssignGameFile(GameFile, 'landmon.dat');
        Reset(GameFile, MonsterRecordBytes);
        LoadMonsterTypes;
      end;
    TownRegion:
      begin
        FreeWanderingGroups;
        FreeMem(WorldMap, WorldMapBytes);
        WorldMap := nil;
        GetMem(LocalMap, LocalMapBytes);
        if (Player.WorldX in [42, 43]) and (Player.WorldY = 41) then
        begin
          SignAreaIndex := 9;
          PrintLeft('Entering castle...');
          AssignGameFile(GameFile, 'castle.map');
          Reset(GameFile, LocalMapBytes);
          CheckIO;
          Seek(GameFile, 2);
          BlockRead(GameFile, LocalMap^, 1);
          Close(GameFile);
          LoadEncounters(200, 224);
          AreaTreasureClass := 2
        end
        else
        begin
          AreaTreasureClass := 1;
          AssignGameFile(GameFile, 'town.map');
          Reset(GameFile, LocalMapBytes);
          CheckIO;
          if (Player.WorldX in [45, 46]) and (Player.WorldY = 43) then
          begin
            SignAreaIndex := 1;
            PrintLeft('Entering the town of Balinar...');
            Seek(GameFile, 0);
            BlockRead(GameFile, LocalMap^, 1);
            Close(GameFile);
            LoadEncounters(0, 24)
          end;
          if (Player.WorldX in [15, 16]) and (Player.WorldY = 57) then
          begin
            SignAreaIndex := 2;
            PrintLeft('Entering the town of Rendyr...');
            Seek(GameFile, 1);
            BlockRead(GameFile, LocalMap^, 1);
            Close(GameFile);
            LoadEncounters(25, 49)
          end;
          if (Player.WorldX in [86, 87]) and (Player.WorldY = 59) then
          begin
            SignAreaIndex := 3;
            PrintLeft('Entering the town of Maninox...');
            Seek(GameFile, 2);
            BlockRead(GameFile, LocalMap^, 1);
            Close(GameFile);
            LoadEncounters(50, 74)
          end;
          if (Player.WorldX in [20, 21]) and (Player.WorldY = 85) then
          begin
            SignAreaIndex := 4;
            PrintLeft('Entering the town of Zachul...');
            Seek(GameFile, 3);
            BlockRead(GameFile, LocalMap^, 1);
            Close(GameFile);
            LoadEncounters(75, 99)
          end;
          if (Player.WorldX in [40, 41]) and (Player.WorldY = 81) then
          begin
            SignAreaIndex := 5;
            PrintLeft('Entering the town of Trocines...');
            Seek(GameFile, 4);
            BlockRead(GameFile, LocalMap^, 1);
            Close(GameFile);
            LoadEncounters(100, 124)
          end;
          if (Player.WorldX in [56, 57]) and (Player.WorldY = 92) then
          begin
            SignAreaIndex := 6;
            PrintLeft('Entering the town of Myron...');
            Seek(GameFile, 5);
            BlockRead(GameFile, LocalMap^, 1);
            Close(GameFile);
            if (Player.Equipment.Progress.Missions.ParchmentFound = 1)
              and (Player.Equipment.Progress.Missions.DalagashKnown = 1)
              and (Player.Equipment.Progress.Missions.MyronLeaderChallenged = 0) then
              LoadEncounters(280, 297)
            else
              LoadEncounters(125, 149)
          end;
        end;
        AssignGameFile(GameFile, 'town.con');
        Reset(GameFile, TileRecordBytes);
        LoadTerrainImages;
        BlocksMovement[7] := 1;
        BlocksMovement[10] := 1;
        BlocksMovement[12] := 1;
        BlocksMovement[13] := 1;
        BlocksMovement[15] := 1;
        BlocksMovement[16] := 1;
        BlocksMovement[17] := 1;
        BlocksMovement[18] := 1;
        BlocksMovement[19] := 1;
        BlocksMovement[20] := 1;
        BlocksMovement[21] := 1;
        BlocksMovement[22] := 1;
        BlocksMovement[25] := 1;
        BlocksMovement[26] := 1;
        BlocksMovement[27] := 1;
        BlocksSight[8] := 1;
        BlocksSight[10] := 1;
        BlocksSight[13] := 1;
        BlocksSight[14] := 1;
        BlocksSight[25] := 1;
        AssignGameFile(GameFile, 'townmon.con');
        Reset(GameFile, TileRecordBytes);
        LoadMonsterImages;
        AssignGameFile(GameFile, 'townmon.dat');
        Reset(GameFile, MonsterRecordBytes);
        LoadMonsterTypes;
        LocalX := 25;
        LocalY := 46;
        Suspicion := 0;
        DungeonLevel := 3
      end;
    DungeonRegion:
      begin
        FreeWanderingGroups;
        FreeMem(WorldMap, WorldMapBytes);
        WorldMap := nil;
        GetMem(LocalMap, LocalMapBytes);
        if ((Player.WorldX = 45) and (Player.WorldY = 4)) or ((Player.WorldX = 105) and (Player.WorldY
          = 10)) then
        begin
          PrintLeft('Entering dungeon...');
          AssignGameFile(GameFile, 'dungeon.map');
          Reset(GameFile, LocalMapBytes);
          CheckIO;
          SignAreaIndex := 11;
          DungeonLevel := 1;
          AreaTreasureClass := 1;
          if (Player.WorldX = 45) and (Player.WorldY = 4) then
            Seek(GameFile, 0)
          else
          begin
            Seek(GameFile, 3);
            AreaTreasureClass := 2
          end
        end;
        if (Player.WorldX = 98) and (Player.WorldY in [93, 94]) then
        begin
          PrintLeft('Entering Vampyr''s Castle...');
          DungeonLevel := 2;
          SignAreaIndex := 13;
          AreaTreasureClass := 3;
          AssignGameFile(GameFile, 'vcastle.map');
          Reset(GameFile, LocalMapBytes);
          CheckIO;
          Seek(GameFile, 1);
          TwZoneSound;
          TwZoneSound
        end;
        if (Player.WorldX in [60, 61]) and (Player.WorldY = 58) then
        begin
          PrintLeft('Entering ruin...');
          AreaTreasureClass := 2;
          AssignGameFile(GameFile, 'ruin.map');
          Reset(GameFile, LocalMapBytes);
          CheckIO;
          Seek(GameFile, 0)
        end;
        if (Player.WorldX in [21, 22]) and (Player.WorldY = 18) then
        begin
          PrintLeft('Entering ruin...');
          AreaTreasureClass := 2;
          AssignGameFile(GameFile, 'ruin.map');
          Reset(GameFile, LocalMapBytes);
          CheckIO;
          Seek(GameFile, 1)
        end;
        BlockRead(GameFile, LocalMap^, 1);
        Close(GameFile);
        if (Player.WorldX = 98) and (Player.WorldY in [93, 94])
          and (Player.Equipment.Progress.Special.MetDalagash = 1) then
        begin
          LocalMap^[25, 12] := 16;
          LocalMap^[26, 12] := 16
        end;
        AssignGameFile(GameFile, 'dungeon.con');
        Reset(GameFile, TileRecordBytes);
        LoadTerrainImages;
        BlocksMovement[7] := 1;
        BlocksMovement[8] := 1;
        BlocksMovement[10] := 1;
        BlocksMovement[11] := 1;
        BlocksMovement[12] := 1;
        BlocksMovement[17] := 1;
        BlocksMovement[20] := 1;
        BlocksMovement[22] := 1;
        BlocksMovement[23] := 1;
        BlocksMovement[24] := 1;
        BlocksMovement[25] := 1;
        BlocksSight[17] := 1;
        BlocksSight[18] := 1;
        BlocksSight[21] := 1;
        BlocksSight[23] := 1;
        BlocksSight[24] := 1;
        BlocksSight[25] := 1;
        if ((Player.WorldX in [60, 61]) and (Player.WorldY = 58)) or ((Player.WorldX in [21, 22])
          and (Player.WorldY = 18)) or ((Player.WorldX = 98) and (Player.WorldY in [93, 94])) then
        begin
          AssignGameFile(GameFile, 'ruinmon.con');
          Reset(GameFile, TileRecordBytes);
          LoadMonsterImages;
          AssignGameFile(GameFile, 'ruinmon.dat');
          Reset(GameFile, MonsterRecordBytes);
          LoadMonsterTypes;
          if (Player.WorldX in [60, 61]) and (Player.WorldY = 58) then
            LoadEncounters(255, 264);
          if (Player.WorldX in [21, 22]) and (Player.WorldY = 18) then
            LoadEncounters(250, 254);
          if (Player.WorldX = 98) and (Player.WorldY in [93, 94]) then
            LoadEncounters(274, 276)
        end
        else
        begin
          AssignGameFile(GameFile, 'dungmon.con');
          Reset(GameFile, TileRecordBytes);
          LoadMonsterImages;
          AssignGameFile(GameFile, 'dungmon.dat');
          Reset(GameFile, MonsterRecordBytes);
          LoadMonsterTypes;
          if (Player.WorldX = 45) and (Player.WorldY = 4) then
            LoadEncounters(265, 266)
        end;
        LocalX := 26;
        LocalY := 46;
        Suspicion := 0
      end;
    HeavenRegion:
      begin
        SignAreaIndex := 10;
        AreaTreasureClass := 3;
        FreeEncounters;
        FreeWanderingGroups;
        if WorldMap <> nil then
        begin
          FreeMem(WorldMap, WorldMapBytes);
          WorldMap := nil;
          GetMem(LocalMap, LocalMapBytes)
        end;
        AssignGameFile(GameFile, 'after.map');
        Reset(GameFile, LocalMapBytes);
        CheckIO;
        Seek(GameFile, 0);
        BlockRead(GameFile, LocalMap^, 1);
        Close(GameFile);
        PrintLeft('But wait...');
        AssignGameFile(GameFile, 'after.con');
        Reset(GameFile, TileRecordBytes);
        LoadTerrainImages;
        PrintLeft('Is the game over already?');
        BlocksMovement[7] := 1;
        BlocksMovement[8] := 1;
        BlocksMovement[10] := 1;
        BlocksMovement[11] := 1;
        BlocksMovement[13] := 1;
        BlocksMovement[14] := 1;
        BlocksMovement[15] := 1;
        BlocksMovement[17] := 1;
        BlocksMovement[18] := 1;
        BlocksMovement[19] := 1;
        BlocksMovement[21] := 1;
        BlocksMovement[22] := 1;
        BlocksMovement[23] := 1;
        BlocksMovement[24] := 1;
        BlocksMovement[25] := 1;
        BlocksMovement[26] := 1;
        BlocksSight[10] := 1;
        BlocksSight[16] := 1;
        BlocksSight[17] := 1;
        BlocksSight[21] := 1;
        AssignGameFile(GameFile, 'lifemon.con');
        Reset(GameFile, TileRecordBytes);
        LoadMonsterImages;
        LoadPlayerImage(Player.Race + 7);
        Player.Health := Player.MaximumHealth;
        PrintLeft('No it''s not!  You''ve arrived at... Heaven.');
        UpdateStats(1);
        AssignGameFile(GameFile, 'lifemon.dat');
        Reset(GameFile, MonsterRecordBytes);
        LoadMonsterTypes;
        LoadEncounters(225, 249);
        LocalX := 25;
        LocalY := 46;
        PutImage(114, 57, PlayerImage^, 0);
        Suspicion := 0
      end
  end;
  Screen.Keys.AreaMode := region
end;

procedure LoadFloor;
var
  i: Byte;
  GuardsAlerted: Boolean;
begin
  FreeWanderingGroups;
  if (Player.WorldX in [42, 43]) and (Player.WorldY = 41) then
  begin
    GuardsAlerted := False;
    for i := 0 to 24 do
      if (Encounters[i]^.State = 1) and (Encounters[i]^.Kind = 2) then
        GuardsAlerted := True;
    AssignGameFile(GameFile, 'castle.map');
    Reset(GameFile, LocalMapBytes);
    CheckIO;
    Seek(GameFile, DungeonLevel - 1);
    SignAreaIndex := DungeonLevel + 6;
    BlockRead(GameFile, LocalMap^, 1);
    Close(GameFile);
    LoadEncounters(DungeonLevel * 25 + 125, DungeonLevel * 25 + 149);
    if GuardsAlerted then
      AlertMonsters
  end;
  if (Player.WorldX = 98) and (Player.WorldY in [93, 94]) then
  begin
    AssignGameFile(GameFile, 'vcastle.map');
    Reset(GameFile, LocalMapBytes);
    CheckIO;
    Seek(GameFile, DungeonLevel - 1);
    BlockRead(GameFile, LocalMap^, 1);
    Close(GameFile);
    SignAreaIndex := DungeonLevel + 11;
    if (DungeonLevel = 2) and (Player.Equipment.Progress.Special.MetDalagash = 1) then
    begin
      LocalMap^[25, 12] := 16;
      LocalMap^[26, 12] := 16
    end;
    if (DungeonLevel = 1) and (Player.Equipment.Progress.Special.MetDalagash = 1) then
      LoadEncounters(271, 272)
    else
      LoadEncounters(DungeonLevel * 3 + 268, DungeonLevel * 3 + 270)
  end;
  if (Player.WorldX = 45) and (Player.WorldY = 4) then
  begin
    AssignGameFile(GameFile, 'dungeon.map');
    Reset(GameFile, LocalMapBytes);
    CheckIO;
    Seek(GameFile, DungeonLevel - 1);
    BlockRead(GameFile, LocalMap^, 1);
    Close(GameFile);
    LoadEncounters(DungeonLevel * 2 + 263, DungeonLevel * 2 + 264)
  end;
  if (Player.WorldX = 105) and (Player.WorldY = 10) then
  begin
    AssignGameFile(GameFile, 'dungeon.map');
    Reset(GameFile, LocalMapBytes);
    CheckIO;
    Seek(GameFile, DungeonLevel + 2);
    BlockRead(GameFile, LocalMap^, 1);
    Close(GameFile)
  end
end;
{$F+}

procedure DrawFrame;
var
  x, y: Byte;
  image: array[1..145, 1..25] of Byte;
begin
  SetActivePage(0);
  SetVisualPage(3);
  ClearDevice;
  SetColor(4);
  Rectangle(0, 0, 639, 199);
  Rectangle(1, 0, 638, 199);
  Rectangle(4, 2, 635, 197);
  Rectangle(5, 2, 634, 197);
  Rectangle(258, 3, 263, 128);
  Rectangle(259, 3, 262, 128);
  Rectangle(6, 129, 633, 131);
  SetColor(12);
  Rectangle(2, 1, 637, 198);
  Rectangle(3, 1, 636, 198);
  Rectangle(260, 2, 261, 129);
  Line(4, 130, 635, 130);
  AssignGameFile(GameFile, 'Vampyr.001');
  Reset(GameFile, 3625);
  Seek(GameFile, 0);
  BlockRead(GameFile, image, 1);
  Close(GameFile);
  for x := 1 to 145 do
    for y := 1 to 25 do
    begin
      PutPixel(x * 2 - 1 + 300, y + 4, image[x, y]);
      PutPixel(x * 2 + 300, y + 4, image[x, y])
    end;
  SetActivePage(0);
  SetVisualPage(0)
end;
{$F-}

procedure InitWorld;
var
  x, y: Byte;
begin
  SetActivePage(3);
  ImageSizeBytes := ImageSize(12, 1, 631, 8);
  GetMem(BlankMessage, ImageSizeBytes);
  GetImage(12, 1, 631, 8, BlankMessage^);
  ImageSizeBytes := ImageSize(12, 1, 631, 54);
  GetMem(MessageScroll, ImageSizeBytes);
  ImageSizeBytes := ImageSize(1, 1, 36, 18);
  GetMem(BlankTileImage, ImageSizeBytes);
  GetImage(1, 1, 36, 18, BlankTileImage^);
  AssignGameFile(GameFile, 'univ.con');
  Reset(GameFile, TileRecordBytes);
  CheckIO;
  for ImageIndex := 0 to 14 do
  begin
    Seek(GameFile, ImageIndex);
    BlockRead(GameFile, ImagePixels, 1);
    for x := 1 to 18 do
      for y := 1 to 18 do
        if ImagePixels[y, x] <> 0 then
        begin
          PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
          PutPixel(y * 2, x, ImagePixels[y, x])
        end;
    GetMem(ActorImages[ImageIndex], ImageSizeBytes);
    GetImage(1, 1, 36, 18, ActorImages[ImageIndex]^);
    PutImage(1, 1, ActorImages[ImageIndex]^, 1)
  end;
  Close(GameFile);
  BlocksSight[0] := 0;
  BlocksSight[1] := 0;
  BlocksSight[2] := 0;
  BlocksSight[3] := 1;
  BlocksSight[4] := 0;
  BlocksSight[5] := 0;
  BlocksSight[6] := 0;
  BlocksSight[28] := 0;
  BlocksMovement[0] := 1;
  BlocksMovement[1] := 1;
  BlocksMovement[2] := 0;
  BlocksMovement[3] := 0;
  BlocksMovement[4] := 0;
  BlocksMovement[5] := 1;
  BlocksMovement[6] := 0;
  BlocksMovement[28] := 1;
  LocalMap := nil;
  GetMem(WorldMap, WorldMapBytes);
  AssignGameFile(GameFile, 'world.map');
  Reset(GameFile, WorldMapBytes);
  CheckIO;
  Seek(GameFile, 0);
  BlockRead(GameFile, WorldMap^, 1);
  Close(GameFile);
  AssignGameFile(GameFile, 'land.con');
  Reset(GameFile, TileRecordBytes);
  CheckIO;
  for ImageIndex := 0 to 19 do
  begin
    Seek(GameFile, ImageIndex);
    BlockRead(GameFile, ImagePixels, 1);
    for x := 1 to 18 do
      for y := 1 to 18 do
        if ImagePixels[y, x] <> 0 then
        begin
          PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
          PutPixel(y * 2, x, ImagePixels[y, x])
        end;
    GetMem(TileImages[ImageIndex], ImageSizeBytes);
    GetImage(1, 1, 36, 18, TileImages[ImageIndex]^);
    PutImage(1, 1, TileImages[ImageIndex]^, 1)
  end;
  Close(GameFile);
  Screen.Keys.AreaMode := WorldRegion;
  for y := 7 to 27 do
  begin
    BlocksMovement[y] := 0;
    BlocksSight[y] := 0
  end;
  BlocksMovement[12] := 1;
  BlocksSight[12] := 1;
  BlocksSight[13] := 1;
  BlocksSight[15] := 1;
  AssignGameFile(GameFile, 'landmon.con');
  Reset(GameFile, TileRecordBytes);
  CheckIO;
  for ImageIndex := 0 to 25 do
  begin
    Seek(GameFile, ImageIndex);
    BlockRead(GameFile, ImagePixels, 1);
    for x := 1 to 18 do
      for y := 1 to 18 do
        if ImagePixels[y, x] <> 0 then
        begin
          PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
          PutPixel(y * 2, x, ImagePixels[y, x])
        end;
    GetMem(ItemImages[ImageIndex], ImageSizeBytes);
    GetImage(1, 1, 36, 18, ItemImages[ImageIndex]^);
    PutImage(1, 1, ItemImages[ImageIndex]^, 1)
  end;
  Close(GameFile);
  AssignGameFile(GameFile, 'landmon.dat');
  Reset(GameFile, MonsterRecordBytes);
  CheckIO;
  for x := 0 to 12 do
  begin
    Seek(GameFile, x);
    BlockRead(GameFile, EnemyTemplates[x], 1)
  end;
  Close(GameFile);
  for x := 1 to 3 do
    ShortEntities[x] := nil;
  for x := 0 to 24 do
    Encounters[x] := nil;
  AssignGameFile(GameFile, 'player.con');
  Reset(GameFile, TileRecordBytes);
  CheckIO;
  Seek(GameFile, Player.Race);
  BlockRead(GameFile, ImagePixels, 1);
  Close(GameFile);
  for x := 1 to 18 do
    for y := 1 to 18 do
      if ImagePixels[y, x] <> 0 then
      begin
        PutPixel(y * 2 - 1, x, ImagePixels[y, x]);
        PutPixel(y * 2, x, ImagePixels[y, x])
      end;
  GetMem(PlayerImage, ImageSizeBytes);
  GetImage(1, 1, 36, 18, PlayerImage^);
  PutImage(1, 1, PlayerImage^, 1);
  DrawFrame;
  SetPalette(5, 5);
  SetPalette(13, 21);
  PutImage(114, 57, PlayerImage^, 0);
  UpdateVisibility(Player.WorldX, Player.WorldY);
  DrawOutdoorTerrain(Player.WorldX, Player.WorldY);
  SignAreaIndex := 0;
  DrawStatsPanel
end;
end.
