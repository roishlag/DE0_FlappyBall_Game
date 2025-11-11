--------------------------------------
-- txtgen_gameover for "GAME OVER !" message
--------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity txtgen_gameover is
   port (
      clk       : in  std_logic;
      count_v   : in  std_logic_vector(9 downto 0);
      count_h   : in  std_logic_vector(9 downto 0);
      char_code : buffer std_logic_vector(5 downto 0);
      pospix_v  : buffer std_logic_vector(2 downto 0);
      pospix_h  : buffer std_logic_vector(2 downto 0)
   );
end txtgen_gameover;

architecture arc_txtgen_gameover of txtgen_gameover is

   signal int_char_code : std_logic_vector(5 downto 0);
   signal int_pospix_h  : std_logic_vector(2 downto 0);
   signal int_pospix_v  : std_logic_vector(2 downto 0);
   signal int_poschr_h  : std_logic_vector(6 downto 0);
   signal int_poschr_v  : std_logic_vector(6 downto 0);

begin

   -- Pixel inside char box
   int_pospix_h <= count_h(2 downto 0);
   int_poschr_h <= count_h(9 downto 3);

   int_pospix_v <= count_v(2 downto 0);
   int_poschr_v <= count_v(9 downto 3);

   ------------------------------------------------------------------
   -- Text: "GAME OVER !"
   ------------------------------------------------------------------
   process(int_poschr_h, int_poschr_v)
   begin
      case conv_integer(int_poschr_v) is

         -- שורה במרכז (480/16 ≈ 30)
         when 30 =>
            case conv_integer(int_poschr_h) is
               when 35 => int_char_code <= "010000"; -- G
               when 36 => int_char_code <= "001010"; -- A
               when 37 => int_char_code <= "010110"; -- M
               when 38 => int_char_code <= "001110"; -- E
               when 39 => int_char_code <= "110000"; -- space
               when 40 => int_char_code <= "011000"; -- O
               when 41 => int_char_code <= "011111"; -- V
               when 42 => int_char_code <= "001110"; -- E
               when 43 => int_char_code <= "011011"; -- R
               when 44 => int_char_code <= "110000"; -- space
               when 45 => int_char_code <= "100101"; -- !
               when others => int_char_code <= "110000"; -- space
            end case;

         when others =>
            int_char_code <= "110000"; -- space
      end case;
   end process;

   ------------------------------------------------------------------
   -- Sync pipeline
   ------------------------------------------------------------------
   process(clk)
   begin
      if rising_edge(clk) then
         char_code <= int_char_code;
         pospix_v  <= int_pospix_v;
         pospix_h  <= int_pospix_h;
      end if;
   end process;

end arc_txtgen_gameover;
