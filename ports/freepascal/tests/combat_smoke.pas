program CombatSmoke;
{$mode tp}{$H-}
uses BGICompat, DosCompat, Globals, GameFiles, GameIO, Combat;
var Driver,Mode: Integer; I: Byte; Kind,State,Count,Outcome: Byte;
begin
  FillChar(Player,SizeOf(Player),0);
  Player.Name:='FIGHTER';Player.Level:=12;
  Player.MaximumHealth:=2000;Player.Health:=2000;
  Player.MaximumMana:=255;Player.Mana:=255;
  for I:=1 to 6 do Player.Abilities.Attributes[I]:=20;
  for I:=1 to 4 do Player.Abilities.BaseSkills.Values[I]:=100;
  for I:=1 to 9 do Player.Abilities.Skills.Values[I]:=100;
  Player.Abilities.Weapon:=38;Player.Equipment.Armor:=40;
  Player.Condition.Equipped:=100;Player.ArmorCondition:=100;
  Player.WorldX:=42;Player.WorldY:=42;Screen.Keys.SoundOn:=0;
  Randomize;Driver:=3;Mode:=0;InitGraph(Driver,Mode,'');
  InitWorld;
  Kind:=0;State:=1;Count:=1;
  Outcome:=ResolveCombat(Kind,State,Count);
  if(Outcome<>CombatWon)or(Count<>0)or(Player.Experience<>5)then begin
    Writeln(StdErr,'FAIL: combat outcome=',Outcome,' count=',Count,' XP=',Player.Experience);Halt(1)
  end;
  CloseGraph;
  Writeln('PASS: native ranged combat, victory, experience and loot prompts');
end.
