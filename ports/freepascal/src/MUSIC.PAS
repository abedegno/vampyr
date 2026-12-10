unit Music;
{$mode tp}{$H-}{$PACKRECORDS 1}{$R-}{$Q-}
{$IFDEF ENDIAN_BIG}{$FATAL This port requires a little-endian target}{$ENDIF}


interface

procedure TitleSong;
procedure RipSound;
procedure ReallyDeadSound;
procedure ScarySound;
procedure TwZoneSound;
procedure CongratsSound;
procedure MagicSound;
procedure MagicSound2;
procedure MagicSound3;
procedure CrunchSound;
procedure PunchSound;
procedure MissSound;
procedure BattleCrySound;
procedure BattleCrySound2;
procedure SirenSound;

implementation

uses DosCompat;

procedure PlayNote(NoteNumber, Duration, PauseTime: Integer);
begin
  case NoteNumber of
    1:
      Sound(100);
    2:
      Sound(112);
    29:
      Sound(120);
    3:
      Sound(128);
    4:
      Sound(134);
    49:
      Sound(140);
    5:
      Sound(151);
    6:
      Sound(169);
    7:
      Sound(187);
    8:
      Sound(200);
    11:
      Sound(257);
    12:
      Sound(290);
    13:
      Sound(328);
    14:
      Sound(343);
    15:
      Sound(389);
    16:
      Sound(438);
    17:
      Sound(491);
    18:
      Sound(520);
    21:
      Sound(512);
    22:
      Sound(574);
    23:
      Sound(656);
    24:
      Sound(687);
    25:
      Sound(774);
    26:
      Sound(866);
    27:
      Sound(958);
    28:
      Sound(1040);
  end;
  Delay(Duration);
  if PauseTime <> 0 then
  begin
    NoSound;
    Delay(PauseTime);
  end;
end;

procedure TitleSong;
begin
  if not KeyPressed then
  begin
    PlayNote(3, 150, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 150, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 150, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(1, 1200, 600);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(2, 150, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(2, 150, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(2, 150, 20);
  end
  else
    Exit;
  Sound(94);
  Delay(1200);
  NoSound;
  Delay(600);
  if not KeyPressed then
  begin
    PlayNote(3, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(1, 110, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(4, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(4, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(4, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(15, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(15, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(15, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(13, 400, 235);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(1, 110, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(4, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(4, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(4, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 110, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 110, 20);
  end
  else
    Exit;
  Sound(370);
  Delay(400);
  NoSound;
  Delay(235);
  if not KeyPressed then
  begin
    PlayNote(17, 125, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(17, 125, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 125, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(15, 250, 80);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(13, 125, 30);
  end
  else
    Exit;
  Sound(370);
  Delay(150);
  NoSound;
  Delay(40);
  if not KeyPressed then
  begin
    PlayNote(17, 125, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(17, 125, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 125, 20);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(15, 250, 80);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(13, 125, 30);
  end
  else
    Exit;
  Sound(370);
  Delay(150);
  NoSound;
  Delay(40);
  if not KeyPressed then
  begin
    PlayNote(17, 125, 30);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(17, 125, 30);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 125, 30);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(15, 550, 200);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(13, 600, 200);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(17, 1200, 600);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(18, 180, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(18, 180, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(18, 180, 40);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(16, 1100, 1);
  end
  else
    Exit;
end;

procedure RipSound;
begin
  PlayNote(1, 800, 100);
  PlayNote(1, 600, 100);
  PlayNote(1, 300, 20);
  PlayNote(1, 800, 100);
  PlayNote(29, 500, 100);
  PlayNote(2, 300, 40);
  PlayNote(2, 500, 80);
  PlayNote(1, 300, 40);
  PlayNote(1, 500, 80);
  Sound(95);
  Delay(300);
  NoSound;
  Delay(40);
  PlayNote(1, 800, 1);
end;

procedure ReallyDeadSound;
begin
  PlayNote(11, 600, 100);
  PlayNote(11, 300, 40);
  PlayNote(14, 1400, 450);
  PlayNote(11, 600, 100);
  PlayNote(14, 265, 40);
  PlayNote(16, 1380, 450);
  PlayNote(11, 450, 90);
  PlayNote(14, 225, 60);
  PlayNote(16, 750, 130);
  PlayNote(11, 450, 90);
  PlayNote(14, 225, 60);
  PlayNote(16, 750, 130);
  PlayNote(11, 450, 90);
  PlayNote(14, 225, 60);
  PlayNote(16, 1350, 450);
  PlayNote(14, 600, 100);
  PlayNote(16, 265, 40);
  PlayNote(18, 1380, 450);
  PlayNote(16, 550, 100);
  PlayNote(14, 265, 40);
  PlayNote(11, 1380, 450);
  PlayNote(11, 550, 100);
  PlayNote(11, 265, 40);
  PlayNote(14, 1400, 1);
end;

procedure ScarySound;
begin
  if not KeyPressed then
  begin
    PlayNote(7, 100, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(6, 100, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(7, 900, 500);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(6, 110, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(5, 110, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(49, 110, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 110, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(29, 650, 100);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 1100, 900);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(7, 100, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(6, 100, 12);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(7, 900, 500);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(49, 400, 30);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(5, 400, 30);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(29, 750, 120);
  end
  else
    Exit;
  if not KeyPressed then
  begin
    PlayNote(3, 1100, 1);
  end
  else
    Exit;
end;

procedure TwZoneSound;
begin
  PlayNote(2, 200, 10);
  PlayNote(29, 200, 10);
  PlayNote(2, 200, 10);
  Sound(89);
  Delay(211);
  NoSound;
  Delay(11);
end;

procedure CongratsSound;
begin
  PlayNote(21, 120, 20);
  PlayNote(23, 120, 20);
  PlayNote(25, 120, 20);
  PlayNote(28, 200, 80);
  PlayNote(25, 110, 20);
  PlayNote(28, 400, 1);
end;

procedure MagicSound;
var
  Step, Frequency: Integer;
begin
  for Step := 12 downto 1 do
  begin
    Frequency := Step * 5 + 20;
    Sound(Frequency);
    Delay(23);
  end;
  NoSound;
end;

procedure MagicSound2;
var
  Step, Frequency: Integer;
begin
  for Step := 15 downto 3 do
  begin
    Frequency := Step * 5 + 20;
    Sound(Frequency);
    Delay(33);
  end;
  NoSound;
end;

procedure MagicSound3;
var
  Step, Frequency: Integer;
begin
  for Step := 20 downto 1 do
  begin
    Frequency := Step * 5 + 25;
    Sound(Frequency);
    Delay(33);
  end;
  NoSound;
end;

procedure CrunchSound;
var
  Step: Integer;
begin
  for Step := 12 downto 4 do
  begin
    Sound(Step * 5);
    Delay(25);
    Sound(125);
    Delay(17);
    Sound(Step * 5);
    Delay(25);
  end;
  NoSound;
end;

procedure PunchSound;
var
  Step, Frequency: Integer;
begin
  for Step := 5 downto 2 do
  begin
    Frequency := Step * 27 - 20;
    Sound(Frequency);
    Delay(20);
  end;
  NoSound;
end;

procedure MissSound;
var
  Step, Frequency, Unused: Integer;
begin
  for Step := 1 to 5 do
  begin
    Frequency := Step * 30 + 40;
    Sound(Frequency);
    Delay(15);
  end;
  NoSound;
end;

procedure BattleCrySound;
begin
  PlayNote(14, 130, 15);
  PlayNote(14, 130, 15);
  PlayNote(14, 130, 15);
  Sound(458);
  Delay(550);
  NoSound;
end;

procedure BattleCrySound2;
begin
  PlayNote(11, 80, 24);
  PlayNote(14, 80, 24);
  PlayNote(16, 150, 30);
  PlayNote(11, 80, 24);
  PlayNote(14, 80, 24);
  PlayNote(16, 150, 30);
  PlayNote(11, 80, 24);
  PlayNote(14, 80, 24);
  PlayNote(16, 220, 1);
end;

procedure SirenSound;
var
  Cycle, Step, Frequency: Integer;
begin
  Cycle := 1;
  repeat
    for Step := 1 to 25 do
    begin
      Frequency := Step * 10 + 500;
      Sound(Frequency);
      Delay(40);
    end;
    for Step := 24 downto 1 do
    begin
      Frequency := Step * 10 + 500;
      Sound(Frequency);
      Delay(40);
    end;
    Cycle := Cycle + 1;
  until Cycle = 3;
  NoSound;
end;
end.
