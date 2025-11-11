-------------------------------------------------
-- A mod 60 counter for RTC (C) Amos Zaslavsky --
-------------------------------------------------

library ieee ;
use ieee.std_logic_1164.all ;
use ieee.std_logic_unsigned.all ;

entity counter60 is
   port ( resetN  : in  std_logic ;
          clk     : in  std_logic ;
          ce      : in  std_logic ;
          count   : out std_logic_vector(3 downto 0) ;
          count10 : out std_logic_vector(3 downto 0) ;
          tc      : out std_logic ) ;
end counter60 ;

architecture arc_counter60 of counter60 is

   signal cnt   : std_logic_vector(3 downto 0) ;
   signal cnt10 : std_logic_vector(3 downto 0) ;

begin

   -- LSD counter (0–9)
   process ( resetN , clk )
   begin
      if resetN = '0' then
         cnt <= "0000" ;
      elsif clk'event and clk = '1' then
         if cnt <= 9 then
            if ce = '1' then
               if cnt = 9 then
                  cnt <= "0000" ;
               else
                  cnt <= cnt + 1 ;
               end if ;
            end if ;
         else
            cnt <= "0000" ;
         end if ;
      end if ;
   end process ;

   -- MSD counter (0–5)
   process ( resetN , clk )
   begin
      if resetN = '0' then
         cnt10 <= "0000" ;
      elsif clk'event and clk = '1' then
         if cnt10 <= 5 and cnt <= 9 then
            if ce = '1' and cnt = 9 then
               if cnt10 = 5 then
                  cnt10 <= "0000" ;
               else
                  cnt10 <= cnt10 + 1 ;
               end if ;
            end if ;
         else
            cnt10 <= "0000" ;
         end if ;
      end if ;
   end process ;

   -- Terminal count comb detector
   tc <= '1' when ce = '1' and cnt = 9 and cnt10 = 5
         else '0' ;

   -- Output assignments
   count   <= cnt ;
   count10 <= cnt10 ;

end arc_counter60 ;
