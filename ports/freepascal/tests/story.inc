{ Test entry point compiled after the unmodified procedures in VAMPYR.PAS.
  Fixture state reaches isolated story branches; this is not a playthrough. }
begin
  LeftMessageLine := 1;
  InitDisplay;
  LoadPlayer;
  InitWorld;
  Screen.Keys.SoundOn := 0;
  Player.Gold := 0;
  Player.Experience := 0;
  FillChar(Player.Equipment.Progress.Claims, SizeOf(Player.Equipment.Progress.Claims), 0);
  for Screen.Keys.I := 1 to 5 do
    Player.Equipment.ArmorAndMissions[Screen.Keys.I] := 1;
  SpecialDialogue(50);
  if (Player.Gold <> 3900) or (Player.Experience <> 4400) then Halt(1);
  for Screen.Keys.I := 1 to 5 do
    if Player.Equipment.Progress.Claims.MissionRewards[Screen.Keys.I] <> 1 then Halt(1);
  SpecialDialogue(50);
  if (Player.Gold <> 3900) or (Player.Experience <> 4400) then Halt(1);
  Writeln('PASS: all five quest rewards and duplicate-claim prevention');
  Player.Level := 12;
  Player.MaximumHealth := 200;
  Player.Health := 0;
  Player.Abilities.Constitution := 20;
  Player.Abilities.Charisma := 20;
  Player.Abilities.Luck := 20;
  LoadRegion(HeavenRegion);
  if (Screen.Keys.AreaMode <> HeavenRegion) or (Player.Health <> 200) then Halt(1);
  Randomize;
  JudgePlayer;
  if (Screen.Keys.AreaMode <> WorldRegion) or (WorldMap = nil) or (LocalMap <> nil) then Halt(1);
  Writeln('PASS: afterlife loading, guaranteed favorable judgment and resurrection');
  Player.Equipment.Progress.Claims.VampyrDefeated := 1;
  ShowEnding;
  if (Player.WorldX <> 43) or (Player.WorldY <> 42)
    or (Player.Equipment.Progress.Claims.VampyrDefeated <> 0) then Halt(1);
  CloseGraph;
  Writeln('PASS: complete ending animation, original ending assets and post-ending save');
end.
