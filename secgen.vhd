-------------------------------------------------
-- Time base generator for RTC (C) Amos Zaslavsky --
-------------------------------------------------
-- Hard to simulate with quartus (use scaled down simulation)
-- Easy to simulate with ModelSim (preferable)!
library ieee ;
use ieee.std_logic_1164.all ;

entity secgen is
   port ( resetN   : in  std_logic ;
          clk      : in  std_logic ;
          sec_gen  : out std_logic ;  -- T = 1 sec
          half_gen : out std_logic ;  -- 1 = 0.5 sec
          sym_gen  : out std_logic ); -- T = 1 sec DC=50%
end secgen ;

architecture arc_secgen of secgen is

   -- You may change this line for your oscillator
   constant clkfreq        : integer := 50000000 ; -- for DE1/DE2
   constant one_sec_count  : integer := clkfreq - 1 ;
   constant half_sec_count : integer := clkfreq / 2 - 1 ;

   signal count            : integer range 0 to one_sec_count ;
   signal internal_sec_gen : std_logic ;
   signal internal_half_gen: std_logic ;
   signal internal_sym_gen : std_logic := '0' ; -- avoid stuck @ 'U'

begin

   -- 1 Hz & 2 Hz (1 clock pulse width) generator
   process ( resetN , clk )
   begin
      if resetN = '0' then
         count <= 0 ;
      elsif clk'event and clk = '1' then
         if one_sec_count <= count then
            count <= 0 ;
         else
            count <= count + 1 ;
         end if ;
      end if ;
   end process ;

   internal_sec_gen <= '1' when count = one_sec_count
                       else '0' ; -- 1 Hz

   internal_half_gen <= '1' when count = half_sec_count
                                 or count = one_sec_count
                        else '0' ; -- 2 Hz

   -- 1 Hz / 50% duty cycle generator & pipeline
   process ( resetN , clk )
   begin
      if resetN = '0' then
         internal_sym_gen <= '0' ;
         sec_gen          <= '0' ;
         half_gen         <= '0' ;
      elsif clk'event and clk = '1' then
         if internal_half_gen = '1' then
            internal_sym_gen <= not internal_sym_gen ;
         end if ;
         sec_gen  <= internal_sec_gen ;
         half_gen <= internal_half_gen ;
      end if ;
   end process ;

   sym_gen <= internal_sym_gen ;

end arc_secgen ;
