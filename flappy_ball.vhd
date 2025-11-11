library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity flappy_ball is
   port (
      clk50      : in  std_logic;  -- 50MHz from board
      resetN     : in  std_logic;  -- Active Low
      rx         : in  std_logic;  -- UART RX

      -- VGA outputs
      HORIZ_SYNC : out std_logic;
      VERT_SYNC  : out std_logic;
      RED        : out std_logic_vector(3 downto 0);
      GREEN      : out std_logic_vector(3 downto 0);
      BLUE       : out std_logic_vector(3 downto 0);

      -- Seven Segment (Active Low)
      HEX0S      : out std_logic_vector(6 downto 0); -- שניות יחידות
      HEX1S      : out std_logic_vector(6 downto 0); -- שניות עשרות
      HEX2S      : out std_logic_vector(6 downto 0); -- דקות יחידות
      HEX3S      : out std_logic_vector(6 downto 0)  -- דקות עשרות
   );
end flappy_ball;


architecture arc_flappy_ball of flappy_ball is

   ----------------------------------------------------------------
   -- Components
   ----------------------------------------------------------------
   component receiver
      generic ( clockfreq : integer := 25000000; baud : integer := 115200 );
      port (
         resetN     : in  std_logic;
         clk        : in  std_logic;
         rx         : in  std_logic;
         read_dout  : in  std_logic;
         rx_ready   : out std_logic;
         dout       : out std_logic_vector(7 downto 0);
         dout_new   : out std_logic;
         dout_ready : out std_logic
      );
   end component;

   component vgasync
      port (
         resetN    : in  std_logic;
         clk       : in  std_logic;
         sync_h    : out std_logic;
         sync_v    : out std_logic;
         count_h   : out std_logic_vector(9 downto 0);
         count_v   : out std_logic_vector(9 downto 0);
         frame_end : out std_logic;
         frame_odd : out std_logic;
         video     : out std_logic
      );
   end component;

   component hexss
      port (
         din : in  std_logic_vector(3 downto 0);
         ss  : out std_logic_vector(6 downto 0)
      );
   end component;

   component txtgen_score
      port (
         clk        : in  std_logic;
         count_h    : in  std_logic_vector(9 downto 0);
         count_v    : in  std_logic_vector(9 downto 0);
         score      : in  integer range 0 to 9999;
         char_code  : out std_logic_vector(5 downto 0);
         pospix_h   : out std_logic_vector(2 downto 0);
         pospix_v   : out std_logic_vector(2 downto 0)
      );
   end component;

   component txtgen_gameover
      port (
         clk       : in  std_logic;
         count_h   : in  std_logic_vector(9 downto 0);
         count_v   : in  std_logic_vector(9 downto 0);
         char_code : out std_logic_vector(5 downto 0);
         pospix_h  : out std_logic_vector(2 downto 0);
         pospix_v  : out std_logic_vector(2 downto 0)
      );
   end component;

   component txtgen_pause
   port (
      clk       : in  std_logic;
      count_v   : in  std_logic_vector(9 downto 0);
      count_h   : in  std_logic_vector(9 downto 0);
      char_code : buffer std_logic_vector(5 downto 0);
      pospix_v  : buffer std_logic_vector(2 downto 0);
      pospix_h  : buffer std_logic_vector(2 downto 0)
   );
   end component;

   component chrgen8
      port (
         clk       : in  std_logic;
         char_code : in  std_logic_vector(5 downto 0);
         pospix_v  : in  std_logic_vector(2 downto 0);
         pospix_h  : in  std_logic_vector(2 downto 0);
         dout      : out std_logic
      );
   end component;

   component secgen
      port (
         resetN    : in  std_logic;
         clk       : in  std_logic;
         sec_gen   : out std_logic;
         half_gen  : out std_logic;
         sym_gen   : out std_logic
      );
   end component;

   component counter60
      port (
         resetN   : in  std_logic;
         clk      : in  std_logic;
         ce       : in  std_logic;
         count    : out std_logic_vector(3 downto 0);
         count10  : out std_logic_vector(3 downto 0);
         tc       : out std_logic
      );
   end component;

   component txtgen_level
      port (
         clk       : in  std_logic;
         count_v   : in  std_logic_vector(9 downto 0);
         count_h   : in  std_logic_vector(9 downto 0);
         level     : in  integer range 0 to 99;

         char_code : buffer std_logic_vector(5 downto 0);
         pospix_v  : buffer std_logic_vector(2 downto 0);
         pospix_h  : buffer std_logic_vector(2 downto 0)
      );
   end component;

   ----------------------------------------------------------------
   -- Signals
   ----------------------------------------------------------------
   signal clk25          : std_logic := '0';
   signal reset_all      : std_logic;

   -- UART
   signal dout           : std_logic_vector(7 downto 0);
   signal dout_ready     : std_logic;
   signal read_dout      : std_logic := '0';
   signal prev_dr        : std_logic := '0';
   signal new_byte_pulse : std_logic := '0';

   -- Jump handshake
   signal jump_req_uart  : std_logic := '0';  
   signal jump_ack       : std_logic := '0';  

   -- Soft reset
   signal soft_reset     : std_logic := '0';  

   -- VGA timing
   signal count_h, count_v : std_logic_vector(9 downto 0);
   signal video            : std_logic;
   signal frame_end_vga    : std_logic;

   -- Game state
   constant R                : integer := 12;  -- ball radius
   constant FLOOR_HEIGHT     : integer := 40;
   constant BORDER_THICKNESS : integer := 4;  
   constant SCREEN_WIDTH     : integer := 640;
   constant SCREEN_HEIGHT    : integer := 480;
   signal ball_x             : integer range 0 to 639 := 100;
   signal ball_y             : integer range 0 to 479 := 200;
   signal vel_y              : integer range -32 to 32 := 0;
   signal collision          : std_logic := '0';

   -- Game constants
   constant GRAVITY        : integer := 1;
   constant JUMP_VELOCITY  : integer := -9;
   constant MAX_FALL_SPEED : integer := 9;
   constant X_SPEED        : integer := 0;

   -- Pixel position
   signal xpix, ypix : integer range 0 to 1023;

   -- draw enable
   signal ball_on   : std_logic;
   signal border_on : std_logic;
   signal floor_on  : std_logic;
   signal pipe_on   : std_logic;
   signal pipe_any_on : std_logic;

   -- Pipes
   constant NUM_PIPES     : integer := 10;
   constant PIPE_WIDTH    : integer := 40;
   constant PIPE_GAP_SIZE : integer := 120;
   constant PIPE_SPACING  : integer := 250;
   type gap_table_t is array (0 to 7) of integer;
   constant GAP_TABLE : gap_table_t := (40, 180, 300, 100, 250, 60, 200, 320);
   signal gap_index   : integer range 0 to 7 := 0;

   type pipe_array_x is array (0 to NUM_PIPES-1) of integer range 
      -PIPE_WIDTH to (SCREEN_WIDTH + (NUM_PIPES-1)*PIPE_SPACING);
   type pipe_array_y is array (0 to NUM_PIPES-1) of integer range 0 to SCREEN_HEIGHT;

   signal pipe_x     : pipe_array_x;
   signal pipe_gap_y : pipe_array_y;
   signal pipe_scored : std_logic_vector(NUM_PIPES-1 downto 0) := (others => '0');

   -- Timer signals
   signal sec_pulse   : std_logic;
   signal sec_units   : std_logic_vector(3 downto 0);
   signal sec_tens    : std_logic_vector(3 downto 0);
   signal min_units   : std_logic_vector(3 downto 0);
   signal min_tens    : std_logic_vector(3 downto 0);

   signal tc_sec      : std_logic;
   signal tc_min      : std_logic;

   signal ce_seconds  : std_logic;
   signal ce_minutes  : std_logic;

   -- Game difficulty
   signal level      : integer range 1 to 10 := 1;
   signal pipe_speed : integer range 1 to 10 := 1;

   -- Pause state
   signal pause_state : std_logic := '0';  -- 0=Run, 1=Pause

   ----------------------------------------------------------------
   -- Text display
   ----------------------------------------------------------------
   -- Score
   signal score_char   : std_logic_vector(5 downto 0);
   signal score_pix_h  : std_logic_vector(2 downto 0);
   signal score_pix_v  : std_logic_vector(2 downto 0);
   signal score_pixel  : std_logic;
   signal score        : integer range 0 to 9999 := 0;

   -- Game over
   signal gameover_char   : std_logic_vector(5 downto 0);
   signal gameover_pix_h  : std_logic_vector(2 downto 0);
   signal gameover_pix_v  : std_logic_vector(2 downto 0);
   signal gameover_pixel  : std_logic;

   -- LEVEL display signals
   signal level_char   : std_logic_vector(5 downto 0);
   signal level_pix_h  : std_logic_vector(2 downto 0);
   signal level_pix_v  : std_logic_vector(2 downto 0);
   signal level_pixel  : std_logic;

   -- PAUSE display signals
   signal pause_char   : std_logic_vector(5 downto 0);
   signal pause_pix_h  : std_logic_vector(2 downto 0);
   signal pause_pix_v  : std_logic_vector(2 downto 0);
   signal pause_pixel  : std_logic;

begin
   ----------------------------------------------------------------
   -- Reset control (חיבור reset חיצוני עם soft_reset)
   ----------------------------------------------------------------
   reset_all <= resetN and (not soft_reset);
   
   ----------------------------------------------------------------
   -- Clock Divider: 50MHz → 25MHz
   ----------------------------------------------------------------
   process(clk50, resetN)
   begin
      if resetN = '0' then
         clk25 <= '0';
      elsif rising_edge(clk50) then
         clk25 <= not clk25;
      end if;
   end process;

   ----------------------------------------------------------------
   -- UART @25MHz
   ----------------------------------------------------------------
   uart_inst: receiver
      generic map ( clockfreq => 25000000, baud => 115200 )
      port map (
         resetN     => resetN,
         clk        => clk25,
         rx         => rx,
         read_dout  => read_dout,
         rx_ready   => open,
         dout       => dout,
         dout_new   => open,
         dout_ready => dout_ready
      );

   -- Detect SPACE (jump) and ENTER (soft reset)
   process(clk25, resetN)
   begin
      if resetN = '0' then
         prev_dr        <= '0';
         new_byte_pulse <= '0';
         read_dout      <= '0';
         jump_req_uart  <= '0';
         soft_reset     <= '0';
         pause_state <= '0';

      elsif rising_edge(clk25) then
         new_byte_pulse <= (not prev_dr) and dout_ready;
         prev_dr        <= dout_ready;
         read_dout      <= new_byte_pulse;

      if new_byte_pulse = '1' then
         if dout = x"20" then
            jump_req_uart <= '1'; -- Spacebar
         elsif dout = x"0D" then
            soft_reset <= '1';    -- Enter = soft reset
         elsif (dout = x"50") or (dout = x"70") then  -- 'P'
            pause_state <= not pause_state; -- Toggle pause
         end if;
      else
         soft_reset <= '0';
      end if;


         if jump_ack = '1' then
            jump_req_uart <= '0';
         end if;
      end if;
   end process;

   ----------------------------------------------------------------
   -- VGA sync @25MHz
   ----------------------------------------------------------------
   vga_inst: vgasync
      port map (
         resetN    => resetN,
         clk       => clk25,
         sync_h    => HORIZ_SYNC,
         sync_v    => VERT_SYNC,
         count_h   => count_h,
         count_v   => count_v,
         frame_end => frame_end_vga,
         frame_odd => open,
         video     => video
      );

   ----------------------------------------------------------------
   -- Score display
   ----------------------------------------------------------------
   txt_score_inst: txtgen_score
      port map (
         clk       => clk25,
         count_h   => count_h,
         count_v   => count_v,
         score     => score,
         char_code => score_char,
         pospix_h  => score_pix_h,
         pospix_v  => score_pix_v
      );

   chr_score_inst: chrgen8
      port map (
         clk       => clk25,
         char_code => score_char,
         pospix_h  => score_pix_h,
         pospix_v  => score_pix_v,
         dout      => score_pixel
      );

   ----------------------------------------------------------------
   -- Game over text
   ----------------------------------------------------------------
   txt_gameover_inst: txtgen_gameover
      port map (
         clk       => clk25,
         count_h   => count_h,
         count_v   => count_v,
         char_code => gameover_char,
         pospix_h  => gameover_pix_h,
         pospix_v  => gameover_pix_v
      );

   chr_gameover_inst: chrgen8
      port map (
         clk       => clk25,
         char_code => gameover_char,
         pospix_h  => gameover_pix_h,
         pospix_v  => gameover_pix_v,
         dout      => gameover_pixel
      );

   ----------------------------------------------------------------
   -- Level text
   ----------------------------------------------------------------

   txt_level_inst: txtgen_level
      port map (
         clk       => clk25,
         count_h   => count_h,
         count_v   => count_v,
         level     => level,
         char_code => level_char,
         pospix_h  => level_pix_h,
         pospix_v  => level_pix_v
      );

   chr_level_inst: chrgen8
      port map (
         clk       => clk25,
         char_code => level_char,
         pospix_h  => level_pix_h,
         pospix_v  => level_pix_v,
         dout      => level_pixel
      );

   txt_pause_inst: txtgen_pause
   port map (
      clk       => clk25,
      count_h   => count_h,
      count_v   => count_v,
      char_code => pause_char,
      pospix_h  => pause_pix_h,
      pospix_v  => pause_pix_v
   );

   chr_pause_inst: chrgen8
      port map (
         clk       => clk25,
         char_code => pause_char,
         pospix_h  => pause_pix_h,
         pospix_v  => pause_pix_v,
         dout      => pause_pixel
      );

   ----------------------------------------------------------------
   -- Game logic
   ----------------------------------------------------------------
   process(clk25, resetN)
      variable next_y    : integer;
      variable new_score : integer;
	  variable max_x : integer := 0;
   begin
      if resetN = '0' or soft_reset = '1' then
         ball_x    <= 100;
         ball_y    <= SCREEN_HEIGHT - FLOOR_HEIGHT - R;
         vel_y     <= 0;
         jump_ack  <= '0';
         collision <= '0';
         score     <= 0;
         for i in 0 to NUM_PIPES-1 loop
            pipe_x(i)      <= SCREEN_WIDTH + i*PIPE_SPACING;
            pipe_gap_y(i) <= GAP_TABLE((i mod 8));
            pipe_scored(i) <= '0';
         end loop;
         level      <= 1;
         pipe_speed <= 1;

      elsif clk25'event and clk25 = '1' then
         jump_ack <= '0';

         if frame_end_vga = '1' then
            if collision = '0' and pause_state = '0' then
               -- gravity
               if vel_y < MAX_FALL_SPEED then
                  vel_y <= vel_y + GRAVITY;
               end if;

               -- jump
               if jump_req_uart = '1' then
                  vel_y    <= JUMP_VELOCITY;
                  jump_ack <= '1';
               end if;

               -- tentative next position
               next_y := ball_y + vel_y;

               -- clamp bottom (floor)
               if (next_y + R) > (SCREEN_HEIGHT - FLOOR_HEIGHT) then
                  ball_y <= SCREEN_HEIGHT - FLOOR_HEIGHT - R;
                  vel_y  <= 0;

               -- clamp flappy_ball (ceiling)
               elsif (next_y - R) < BORDER_THICKNESS then
                  ball_y <= R + BORDER_THICKNESS;
                  vel_y  <= 0;

               else
                  ball_y <= next_y;
               end if;

               -- pipes movement + scoring
               for i in 0 to NUM_PIPES-1 loop
                  -- הזזה של הצינור שמאלה
                  pipe_x(i) <= pipe_x(i) - pipe_speed;

                  -- אם הצינור יצא מהמסך משמאל → החזר אותו אחרי הצינור הרחוק ביותר
                  if pipe_x(i) < -PIPE_WIDTH then
                     -- מצא את הצינור הרחוק ביותר
                     max_x := 0;
                     for j in 0 to NUM_PIPES-1 loop
                        if pipe_x(j) > max_x then
                           max_x := pipe_x(j);
                        end if;
                     end loop;

                     -- מקם את הצינור אחרי הצינור הרחוק ביותר במרחק קבוע
                     pipe_x(i)     <= max_x + PIPE_SPACING;
                     pipe_gap_y(i) <= GAP_TABLE(gap_index);
                     pipe_scored(i) <= '0';

                     -- advance index
                     if gap_index = 7 then
                        gap_index <= 0;
                     else
                        gap_index <= gap_index + 1;
                     end if;
                  end if;

                  -- ניקוד (רק אם הצינור עדיין לא נספר)
                  if (pipe_x(i) + PIPE_WIDTH < ball_x) and
                     (pipe_scored(i) = '0') and
                     (collision = '0') then

                     new_score := score + 10;
                     score     <= new_score;
                     pipe_scored(i) <= '1';  -- מסומן שנספר

                     -- LEVEL UP כל 30 נקודות
                     if (new_score mod 30 = 0) then
                        if level < 10 then
                           level      <= level + 1;
                           pipe_speed <= pipe_speed + 1;
                        end if;
                     end if;
                  end if;
               end loop;


               -- collision detection
               for i in 0 to NUM_PIPES-1 loop
                  if (ball_x + R >= pipe_x(i)) and (ball_x - R < pipe_x(i) + PIPE_WIDTH) then
                     if (ball_y - R < pipe_gap_y(i)) or
                        (ball_y + R > pipe_gap_y(i) + PIPE_GAP_SIZE) then
                        collision <= '1';
                     end if;
                  end if;
               end loop;

            end if;
         end if;
      end if;
   end process;



   ----------------------------------------------------------------
   -- Draw ball + border + floor + pipes
   ----------------------------------------------------------------
   xpix <= to_integer(unsigned(count_h));
   ypix <= to_integer(unsigned(count_v));

   ball_on <= '1' when (video = '1') and
                     ((xpix - ball_x)*(xpix - ball_x) +
                      (ypix - ball_y)*(ypix - ball_y) <= R*R)
              else '0';

   border_on <= '1' when (video = '1') and
                     (xpix < BORDER_THICKNESS or xpix >= SCREEN_WIDTH - BORDER_THICKNESS or
                      ypix < BORDER_THICKNESS or ypix >= SCREEN_HEIGHT - BORDER_THICKNESS)
                else '0';

   floor_on <= '1' when (video = '1') and
                     (ypix >= SCREEN_HEIGHT - FLOOR_HEIGHT)
               else '0';

   process(xpix, ypix, pipe_x, pipe_gap_y)
   begin
      pipe_any_on <= '0';
      for i in 0 to NUM_PIPES-1 loop
         if (xpix >= pipe_x(i) and xpix < pipe_x(i)+PIPE_WIDTH) and
            not(ypix >= pipe_gap_y(i) and ypix < pipe_gap_y(i)+PIPE_GAP_SIZE) then
            pipe_any_on <= '1';
         end if;
      end loop;
   end process;

   pipe_on <= pipe_any_on;

   ----------------------------------------------------------------
   -- Color Selection
   ----------------------------------------------------------------
   process(ball_on, border_on, pipe_on, floor_on, video, collision,
           score_pixel, gameover_pixel, pause_state, pause_pixel, level_pixel)
   begin
      if video = '0' then
         RED   <= (others => '0');
         GREEN <= (others => '0');
         BLUE  <= (others => '0');

      elsif pause_state = '1' and pause_pixel = '1' then
         RED   <= (others => '1');
         GREEN <= (others => '0');
         BLUE  <= (others => '1');  -- סגול


      elsif collision = '1' and gameover_pixel = '1' then
         -- Show "GAME OVER !" in red
         RED   <= (others => '1');
         GREEN <= (others => '0');
         BLUE  <= (others => '0');

      elsif score_pixel = '1' then
         -- Score in yellow
         RED   <= (others => '1');
         GREEN <= (others => '1');
         BLUE  <= (others => '0');

      elsif level_pixel = '1' then
         RED   <= (others => '0');
         GREEN <= (others => '1');
         BLUE  <= (others => '1');  -- טורקיז/תכלת


      elsif ball_on = '1' then
         RED   <= (others => '1');
         GREEN <= (others => '0');
         BLUE  <= (others => '0');

      elsif border_on = '1' then
         RED   <= (others => '1');
         GREEN <= (others => '1');
         BLUE  <= (others => '1');

      elsif pipe_on = '1' then
         RED   <= (others => '0');
         GREEN <= (others => '1');
         BLUE  <= (others => '0');

      elsif floor_on = '1' then
         RED   <= (others => '0');
         GREEN <= (others => '1');
         BLUE  <= (others => '0');

      else
         RED   <= (others => '0');
         GREEN <= (others => '0');
         BLUE  <= (others => '0');
      end if;
   end process;

   ----------------------------------------------------------------
   -- Second generator (1 Hz pulse)
   ----------------------------------------------------------------
   secgen_inst: secgen
      port map (
         resetN   => reset_all,
         clk      => clk50,
         sec_gen  => sec_pulse,
         half_gen => open,
         sym_gen  => open
      );

   ----------------------------------------------------------------
   -- Timer enables (stop when collision occurs)
   ----------------------------------------------------------------
   ce_seconds <= sec_pulse when (collision = '0' and pause_state = '0') else '0';
   ce_minutes <= tc_sec    when (collision = '0' and pause_state = '0') else '0';


   ----------------------------------------------------------------
   -- Seconds counter (0–59)
   ----------------------------------------------------------------
   sec_counter: counter60
      port map (
         resetN   => reset_all,
         clk      => clk50,
         ce       => ce_seconds,
         count    => sec_units,
         count10  => sec_tens,
         tc       => tc_sec
      );
   ----------------------------------------------------------------
   -- Minutes counter (0–59)
   ----------------------------------------------------------------
   min_counter: counter60
      port map (
         resetN   => reset_all,
         clk      => clk50,
         ce       => ce_minutes,
         count    => min_units,
         count10  => min_tens,
         tc       => tc_min
      );

   ----------------------------------------------------------------
   -- Seven Segment display (MM:SS)
   ----------------------------------------------------------------
   hex0_timer: hexss port map ( din => sec_units, ss => HEX0S ); -- שניות יחידות
   hex1_timer: hexss port map ( din => sec_tens, ss => HEX1S );  -- שניות עשרות
   hex2_timer: hexss port map ( din => min_units, ss => HEX2S ); -- דקות יחידות
   hex3_timer: hexss port map ( din => min_tens, ss => HEX3S );  -- דקות עשרות

end arc_flappy_ball;
