--------------------------------------
-- txtgen_pause for "PAUSE" message
--------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity txtgen_pause is
   port (
      clk       : in  std_logic;
      count_v   : in  std_logic_vector(9 downto 0);
      count_h   : in  std_logic_vector(9 downto 0);
      char_code : buffer std_logic_vector(5 downto 0);
      pospix_v  : buffer std_logic_vector(2 downto 0);
      pospix_h  : buffer std_logic_vector(2 downto 0)
   );
end txtgen_pause;

architecture arc_txtgen_pause of txtgen_pause is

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
   -- Text: "PAUSE"
   ------------------------------------------------------------------
   process(int_poschr_h, int_poschr_v)
   begin
      case conv_integer(int_poschr_v) is

         -- שורה במרכז (480/16 ≈ 30)
         when 30 =>
            case conv_integer(int_poschr_h) is
               when 38 => int_char_code <= "011001"; -- P
               when 39 => int_char_code <= "001010"; -- A
               when 40 => int_char_code <= "011110"; -- U
               when 41 => int_char_code <= "011100"; -- S
               when 42 => int_char_code <= "001110"; -- E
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

end arc_txtgen_pause;
