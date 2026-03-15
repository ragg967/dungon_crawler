with Ada.Text_IO;             use Ada.Text_IO;
with Ada.Characters.Handling; use Ada.Characters.Handling;
with Ada.Numerics.Discrete_Random;

procedure Dungon_Crawler is
   --  Discrete_Random needs a discrete type to pull from.
   --  We give it a range of all valid map coordinates (1..18).
   --  When we call Random(Gen) it gives us a number in that range.
   type RandRange is new Integer range 1 .. 18;
   package Rand is new Ada.Numerics.Discrete_Random (RandRange);
   use Rand;
   Gen : Generator;

   MaxSize      : constant := 18;
   Max_Monsters : constant := 5;

   type MapData is array (1 .. MaxSize, 1 .. MaxSize) of Character;
   type MapInfo is record
      Data   : MapData := (others => (others => ' '));
      Width  : Positive := MaxSize;
      Height : Positive := MaxSize;
   end record;
   type Vector2 is record
      X : Integer;
      Y : Integer;
   end record;
   type Human is record
      Position     : Vector2;
      Gold, Health : Natural;
   end record;
   type Monster is record
      Position       : Vector2;
      Damage, Health : Integer;
      Alive          : Boolean;
   end record;
   type MonsterArray is array (1 .. Max_Monsters) of Monster;

   Input         : String (1 .. 10);
   Last          : Natural;
   Player        : Human        := ((X => 2, Y => 2), 0, 100);
   Monsters      : MonsterArray;
   Fighting      : Boolean      := False;
   FoeIndex      : Integer      := 0;
   GameIsRunning : Boolean      := True;

   MapS1 : constant MapInfo :=
      (Width  => 6,
       Height => 6,
       Data   =>
       (1      => ('#', '#', '#', '#', '#', '#', others => ' '),
        2      => ('#', ' ', ' ', ' ', ' ', '#', others => ' '),
        3      => ('#', ' ', ' ', ' ', ' ', '#', others => ' '),
        4      => ('#', ' ', ' ', ' ', ' ', '#', others => ' '),
        5      => ('#', ' ', ' ', ' ', ' ', '#', others => ' '),
        6      => ('#', '#', '#', '#', '#', '#', others => ' '),
        others => (others => ' ')));
   MapS2 : constant MapInfo :=
      (Width  => 12,
       Height => 12,
       Data   =>
       (1      => ('#', '#', '#', '#', '#', '#', '#', '#', '#', '#', '#', '#', others => ' '),
        12     => ('#', '#', '#', '#', '#', '#', '#', '#', '#', '#', '#', '#', others => ' '),
        others => ('#', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', '#', others => ' ')));
   MapS3 : constant MapInfo :=
      (Width => 18, Height => 18,
       Data  =>
       (1      => (others => '#'),
        18     => (others => '#'),
        others => ('#', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', '#')));
   Map : MapInfo;

   --  SpawnMonsters picks random (X, Y) positions for each monster.
   --  It keeps re-rolling until it lands on an empty floor tile ' '
   --  so monsters never spawn inside walls or on the player.
   --  Random(Gen) returns a value in RandRange (1..18).
   --  We clamp it to the map dimensions with mod so it stays in bounds.
   procedure SpawnMonsters (M : MapInfo) is
      RX, RY : Integer;
   begin
      for I in Monsters'Range loop
         loop
            --  mod Width gives 0..Width-1, so +1 shifts to 1..Width
            RX := (Integer (Random (Gen)) mod M.Width) + 1;
            RY := (Integer (Random (Gen)) mod M.Height) + 1;
            exit when M.Data (RY, RX) = ' '
            and then not (RX = Player.Position.X
                          and then RY = Player.Position.Y);
         end loop;
         Monsters (I) :=
            (Position => (X => RX, Y => RY),
             Damage   => 5,
             Health   => 20,
             Alive    => True);
      end loop;
   end SpawnMonsters;

   procedure PrintMap (M : MapInfo) is
      Cell : Character;
   begin
      for Row in 1 .. M.Height loop
         for Col in 1 .. M.Width loop
            if Row = Player.Position.Y and then Col = Player.Position.X then
               Put ('@');
            else
               --  Check if a living monster is at this cell
               Cell := M.Data (Row, Col);
               for I in Monsters'Range loop
                  if Monsters (I).Alive
                     and then Monsters (I).Position.Y = Row
                     and then Monsters (I).Position.X = Col
                  then
                     Cell := '&';
                  end if;
               end loop;
               Put (Cell);
            end if;
         end loop;
         New_Line;
      end loop;
      Put_Line ("@ you  & enemy  * treasure");
      Put_Line ("Gold:" & Player.Gold'Image & "  HP:" & Player.Health'Image);
   end PrintMap;

   procedure CheckSurroundings is
   begin
      Fighting  := False;
      FoeIndex  := 0;
      for I in Monsters'Range loop
         if Monsters (I).Alive then
            declare
               DX : Integer :=
                  abs (Monsters (I).Position.X - Player.Position.X);
               DY : Integer :=
                  abs (Monsters (I).Position.Y - Player.Position.Y);
            begin
               if DX <= 1 and then DY <= 1 then
                  Fighting := True;
                  FoeIndex := I;
               end if;
            end;
         end if;
      end loop;
   end CheckSurroundings;

   procedure ReadFightAction is
   begin
      Put_Line ("A monster approaches! HP:" & Monsters (FoeIndex).Health'Image);
      Put_Line ("(Attack. Run. Dance.)");
      Put ("What will you do?: ");
      Get_Line (Input, Last);
      if To_Lower (Input (1 .. Last)) = "attack" then
         declare
            --  Random damage between 1 and 10
            Damage : Integer := (Integer (Random (Gen)) mod 10) + 1;
         begin
            Put_Line ("You deal" & Damage'Image & " damage!");
            Monsters (FoeIndex).Health := Monsters (FoeIndex).Health - Damage;
            if Monsters (FoeIndex).Health <= 0 then
               Monsters (FoeIndex).Alive := False;
               Put_Line ("Monster defeated!");
               Fighting := False;
            else
               --  Monster hits back
               Player.Health := Player.Health - Monsters (FoeIndex).Damage;
               Put_Line
                  ("Monster hits back for" & Monsters (FoeIndex).Damage'Image
                   & "! Your HP:" & Player.Health'Image);
               if Player.Health <= 0 then
                  Put_Line ("You have died.");
                  GameIsRunning := False;
               end if;
            end if;
         end;
      elsif To_Lower (Input (1 .. Last)) = "run" then
         --  Move player back one step to escape
         Player.Position.Y := Player.Position.Y + 1;
         Fighting          := False;
         Put_Line ("You ran away!");
      elsif To_Lower (Input (1 .. Last)) = "dance" then
         Put_Line ("Sick moves.");
      else
         null;
      end if;
   end ReadFightAction;

   procedure ReadMapAction is
   begin
      Put_Line ("(Use. Up. Down. Left. Right. Exit)");
      Put ("What do you want to do?: ");
      Get_Line (Input, Last);
      if To_Lower (Input (1 .. Last)) = "exit"
         or else To_Lower (Input (1 .. Last)) = "q"
      then
         Put_Line ("Bye Bye.");
         GameIsRunning := False;
      elsif To_Lower (Input (1 .. Last)) = "use"
         and then Map.Data (Player.Position.Y, Player.Position.X) = '*'
      then
         Player.Gold                                     := Player.Gold + 10;
         Map.Data (Player.Position.Y, Player.Position.X) := ' ';
         Put_Line ("You picked up treasure! Gold:" & Player.Gold'Image);
      elsif To_Lower (Input (1 .. Last)) = "up"
         and then Map.Data (Player.Position.Y - 1, Player.Position.X) /= '#'
      then
         Player.Position.Y := Player.Position.Y - 1;
      elsif To_Lower (Input (1 .. Last)) = "down"
         and then Map.Data (Player.Position.Y + 1, Player.Position.X) /= '#'
      then
         Player.Position.Y := Player.Position.Y + 1;
      elsif To_Lower (Input (1 .. Last)) = "left"
         and then Map.Data (Player.Position.Y, Player.Position.X - 1) /= '#'
      then
         Player.Position.X := Player.Position.X - 1;
      elsif To_Lower (Input (1 .. Last)) = "right"
         and then Map.Data (Player.Position.Y, Player.Position.X + 1) /= '#'
      then
         Player.Position.X := Player.Position.X + 1;
      else
         null;
      end if;
   end ReadMapAction;

begin
   Reset (Gen);

   Put ("What map size do you want? (1 - 3, 1 is default): ");
   Get_Line (Input, Last);
   if Input (1 .. Last) = "2" then
      Map := MapS2;
   elsif Input (1 .. Last) = "3" then
      Map := MapS3;
   else
      Map := MapS1;
   end if;

   SpawnMonsters (Map);

   while GameIsRunning loop
      PrintMap (Map);
      CheckSurroundings;
      if Fighting then
         ReadFightAction;
      else
         ReadMapAction;
      end if;
   end loop;

end Dungon_Crawler;
