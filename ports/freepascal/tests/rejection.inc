{ A guaranteed unfavorable judgment must reach the original exit prompt. }
begin
  LeftMessageLine := 1;
  InitDisplay;
  LoadPlayer;
  InitWorld;
  Screen.Keys.SoundOn := 0;
  FillChar(Player.Equipment.Progress, SizeOf(Player.Equipment.Progress), 0);
  Player.Level := 1;
  Player.Abilities.Constitution := 10;
  Player.Abilities.Charisma := 10;
  Player.Abilities.Luck := 10;
  LoadRegion(HeavenRegion);
  Writeln('Rejection scenario ready');
  Randomize;
  JudgePlayer;
  { RejectResurrection exits with 0. Returning here is a failed test. }
  Halt(1);
end.
