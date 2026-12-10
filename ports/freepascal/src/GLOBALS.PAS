unit Globals;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}

interface

const
  { Regions }
  WorldRegion = 1;
  TownRegion = 2;
  DungeonRegion = 3;
  HeavenRegion = 4;
  { Races }
  RaceHuman = 0;
  RaceDwarf = 1;
  RaceElf = 2;
  RaceCorantir = 3;
  RaceVictor = 4;
  RaceBrian = 5;
  { Temporary spell effects }
  NoEffect = 0;
  WizardEye = 1;
  MysticalBoost = 2;
  Heroism = 3;
  SpellProtection = 4;
  Shield = 5;
  IronSkin = 6;
  Confusion = 7;
  TimeDelay = 8;
  { Palette fades }
  FadeOut = 1;
  FadeIn = 2;
  { Route directions }
  BoatNorth = 1;
  BoatEast = 2;
  BoatWest = 3;
  BoatSouth = 4;
  { File and map sizes }
  PlayerRecordBytes = 77;
  EncounterRecordBytes = 147;
  SignRecordBytes = 144;
  MapCharacterBytes = 148;
  MonsterRecordBytes = 28;
  TileRecordBytes = 324;
  WorldMapBytes = 11000;
  LocalMapBytes = 2500;
  BoatCourseBytes = 25;
  { Extended cursor keys }
  KeyRight = #77;
  KeyLeft = #75;
  KeyDown = #80;
  KeyUp = #72;
  { Combat results }
  CombatWon = 0;
  CombatLost = 1;
  PlayerRetreated = 2;
  EnemyRetreated = 3;
  CombatContinues = 10;
  NoTarget = 255;
  { Monster abilities }
  AbilityNone = 0;
  AbilityMagicMissiles = 1;
  AbilityFireball = 2;
  AbilityRustArmor = 3;
  AbilityRegeneration = 4;
  { Treasure classes }
  TreasureNoGold = 0;
  TreasureSmall = 1;
  TreasureMedium = 2;
  TreasureLarge = 3;
  TreasureVampyr = 5;
  TreasureTalisman = 6;

type
  TKeys = record
    Key, Reply: Char;
    I: Byte;
    Extended, HearMonsters: Boolean;
    Reserved, SoundOn, AreaMode: Byte
  end;
  { The zero-indexed visibility margin shares storage with Keys. }
  TScreenState = record
    case Byte of
    0: (Keys: TKeys; Visibility: array[1..7, 1..7] of Byte);
    1: (LastKey: Char; VisibilityWithMargin: array[0..7, 1..7] of Byte)
  end;
  TBaseSkills = record
    case Byte of
    0: (Attack, Defense, OffensiveMagic, DefensiveMagic: Byte);
    1: (Values: array[1..4] of Byte)
  end;
  TSkills = record
    case Byte of
    0: (Attack, Defense, OffensiveMagic, DefensiveMagic, MiscMagic, LockPicking, Climbing, Stealing,
      Perception: Byte);
    1: (Values: array[1..9] of Byte)
  end;
  { Attribute and skill arrays share the named fields below. }
  TAbilities = record
    case Byte of
    0: (Strength, Intelligence, Dexterity, Constitution, Charisma,
      Luck: Byte; BaseSkills: TBaseSkills; Skills: TSkills; Weapon: Byte);
    1: (Attributes: array[1..6] of Byte);
    2: (PrimaryAttributes: array[1..5] of Byte; AttributeSkillScores: array[0..9] of Byte);
    3: (AttributesAndTraining: array[1..9] of Byte; SkillScores: array[0..9] of Byte)
  end;
  { Myron is flagged when the leader is challenged, before combat. }
  TQuestMissions = record
    case Byte of
    0: (ParchmentFound, DalagashKnown, MyronLeaderChallenged, TalismanFound, SageFound: Byte);
    1: (Values: array[0..4] of Byte)
  end;
  { Victory and the five claimed mission rewards occupy consecutive bytes. }
  TQuestClaims = record
    case Byte of
    0: (VampyrDefeated, ParchmentRewarded, DalagashRewarded, MyronRewarded, TalismanRewarded,
      SageRewarded: Byte);
    1: (EndGameFlag: Byte; MissionRewards: array[1..5] of Byte)
  end;
  TSpecialItems = record
    case Byte of
    0: (BlueRose, MetDalagash, BoughtDrinks, RustArmor: Byte);
    1: (Values: array[1..4] of Byte)
  end;
  TQuestProgress = record
    case Byte of
    0: (Missions: TQuestMissions; Claims: TQuestClaims; Special: TSpecialItems);
    1: (MissionAndVictoryFlags: array[1..6] of Byte)
  end;
  TEquipment = record
    case Byte of
    0: (Armor: Byte; Progress: TQuestProgress);
    { Index zero is armor; indices 1..5 are the mission flags. }
    1: (ArmorAndMissions: array[0..5] of Byte)
  end;
  { The counter advances toward 100; the five remaining bytes hold weapons. }
  TInventory = record
    EffectTurns: Byte;
    Backpack: array[1..5] of Byte
  end;
  TItemCondition = record
    case Byte of
    0: (SignedValues: array[0..5] of ShortInt);
    1: (Values: array[0..5] of Byte);
    2: (Equipped: ShortInt; Pack: array[1..5] of Byte)
  end;
  TPlayer = record
    Name: string[10];
    Race, Level: Byte;
    MaximumHealth, Health, Gold: Integer;
    Experience: LongInt;
    MaximumMana, Mana: Byte;
    Abilities: TAbilities;
    Equipment: TEquipment;
    WorldX, WorldY, Effect: Byte;
    Inventory: TInventory;
    Condition: TItemCondition;
    ArmorCondition: ShortInt
  end;
  TMap = array[1..50, 1..50] of Byte;
  TWorldMap = array[1..110, 1..100] of Byte;
  TMonsterHealth = record
    case Byte of
    0: (Value: Integer);
    1: (Low, High: Byte)
  end;
  TEnemyTemplate = record
    Name: string[15];
    Health: TMonsterHealth;
    Experience: Word;
    AttackSkill, ArmorRating, Weapon, Armor, MaxGroup, MagicResistance, TreasureClass, Ability: Byte
  end;
  TWanderingMonster = record
    Kind, State, MemberCount, X, Y, OldTile: Byte
  end;
  PWanderingMonster = ^TWanderingMonster;
  { ENCONTER.SET stores the first 147 bytes; OldTile is added in memory. }
  TMapCharacter = record
    Kind, State, MemberCount, X, Y: Byte;
    First, Second: string[70];
    OldTile: Byte
  end;
  PMapCharacter = ^TMapCharacter;

var
  Screen: TScreenState;
  LocalMap: ^TMap;
  WorldMap: ^TWorldMap;
  BlocksMovement, BlocksSight: array[0..29] of Byte;
  TileImages: array[0..19] of Pointer;
  ActorImages: array[0..14] of Pointer;
  BlankTileImage: Pointer;
  Player: TPlayer;
  EnemyTemplates: array[0..12] of TEnemyTemplate;
  ItemImages: array[0..25] of Pointer;
  ShortEntities: array[0..3] of PWanderingMonster;
  Encounters: array[0..24] of PMapCharacter;
  LocalX, LocalY: Byte;
  GameFile: file;
  ImageSizeBytes: SizeUInt;
  ImagePixels: array[1..18, 1..18] of Byte;
  BlankMessage, MessageScroll: Pointer;
  RightMessageLine, LeftMessageLine, ImageIndex: Byte;
  PlayerImage: Pointer;
  DungeonLevel, ViewY, ViewX: Byte;
  Suspicion: ShortInt;
  AreaTreasureClass, SignAreaIndex: Byte;

implementation
{$IF SizeOf(Integer)<>2}{$FATAL TP Integer must be 16-bit}{$ENDIF}
{$IF SizeOf(TPlayer)<>77}{$FATAL Player record must be 77 bytes}{$ENDIF}
{$IF SizeOf(TEnemyTemplate)<>28}{$FATAL Monster record must be 28 bytes}{$ENDIF}
{$IF SizeOf(TMapCharacter)<>148}{$FATAL Map character must be 148 bytes}{$ENDIF}
{$IF SizeOf(TWanderingMonster)<>6}{$FATAL Wandering group must be 6 bytes}{$ENDIF}

end.
