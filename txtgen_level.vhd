--------------------------------------
-- txtgen_level for "LEVEL : XX"
--------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity txtgen_level is
   port (
      clk       : in  std_logic;
      count_v   : in  std_logic_vector(9 downto 0);
      count_h   : in  std_logic_vector(9 downto 0);
      level     : in  integer range 0 to 99;

      char_code : buffer std_logic_vector(5 downto 0);
      pospix_v  : buffer std_logic_vector(2 downto 0);
      pospix_h  : buffer std_logic_vector(2 downto 0)
   );
end txtgen_level;

architecture arc_txtgen_level of txtgen_level is

   signal int_char_code : std_logic_vector(5 downto 0);
   signal int_pospix_h  : std_logic_vector(2 downto 0);
   signal int_pospix_v  : std_logic_vector(2 downto 0);
   signal int_poschr_h  : std_logic_vector(6 downto 0);
   signal int_poschr_v  : std_logic_vector(6 downto 0);

   signal level_tens, level_ones : integer range 0 to 9;

begin
   -- פיקסל בתוך תו
   int_pospix_h <= count_h(2 downto 0);
   int_poschr_h <= count_h(9 downto 3);

   int_pospix_v <= count_v(2 downto 0);
   int_poschr_v <= count_v(9 downto 3);

   -- ספרות level
   level_tens <= (level / 10) mod 10;
   level_ones <= level mod 10;

   ------------------------------------------------------------------
   -- שורת טקסט: "LEVEL : XX"
   -- מוצגת בשורה 3 (אפשר לשנות index אם צריך)
   ------------------------------------------------------------------
   process(int_poschr_h, int_poschr_v, level_tens, level_ones)
   begin
      int_char_code <= "110000"; -- space

      if to_integer(unsigned(int_poschr_v)) = 4 then
         case to_integer(unsigned(int_poschr_h)) is
            when 2  => int_char_code <= "010101"; -- L
            when 3  => int_char_code <= "001110"; -- E
            when 4  => int_char_code <= "011111"; -- V
            when 5  => int_char_code <= "001110"; -- E
            when 6  => int_char_code <= "010101"; -- L
            when 7  => int_char_code <= "110000"; -- space
            when 8  => int_char_code <= "111110"; -- :
            when 9  => int_char_code <= "110000"; -- space

            when 10 => int_char_code <= std_logic_vector(to_unsigned(level_tens,6));
            when 11 => int_char_code <= std_logic_vector(to_unsigned(level_ones,6));

            when others => int_char_code <= "110000"; -- space
         end case;
      end if;
   end process;

   ------------------------------------------------------------------
   -- Pipeline
   ------------------------------------------------------------------
   process(clk)
   begin
      if rising_edge(clk) then
         char_code <= int_char_code;
         pospix_v  <= int_pospix_v;
         pospix_h  <= int_pospix_h;
      end if;
   end process;

end arc_txtgen_level;
