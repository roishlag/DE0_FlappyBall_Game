--------------------------------------
-- txtgen_score for "SCORE : XXXX"
-- ????? ?-chrgen8.MIF
--------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity txtgen_score is
   port (
      clk       : in  std_logic;
      count_v   : in  std_logic_vector(9 downto 0);
      count_h   : in  std_logic_vector(9 downto 0);
      score     : in  integer range 0 to 9999;

      char_code : buffer std_logic_vector(5 downto 0);
      pospix_v  : buffer std_logic_vector(2 downto 0);
      pospix_h  : buffer std_logic_vector(2 downto 0)
   );
end txtgen_score;

architecture arc_txtgen_score of txtgen_score is

   signal int_char_code : std_logic_vector(5 downto 0);
   signal int_pospix_h  : std_logic_vector(2 downto 0);
   signal int_pospix_v  : std_logic_vector(2 downto 0);
   signal int_poschr_h  : std_logic_vector(6 downto 0);
   signal int_poschr_v  : std_logic_vector(6 downto 0);

   -- ????? ??????
   signal score_thou, score_hund, score_tens, score_ones : integer range 0 to 9;

begin
   -- Pixel inside character box
   int_pospix_h <= count_h(2 downto 0);
   int_poschr_h <= count_h(9 downto 3);

   int_pospix_v <= count_v(2 downto 0);
   int_poschr_v <= count_v(9 downto 3);

   -- ????? ????? ??????
   score_thou <= (score / 1000) mod 10;
   score_hund <= (score / 100) mod 10;
   score_tens <= (score / 10) mod 10;
   score_ones <= score mod 10;

   ------------------------------------------------------------------
   -- ???? ??????: "SCORE : XXXX"
   -- ????? ?????? 2 ????? 2
   ------------------------------------------------------------------
   process(int_poschr_h, int_poschr_v,
           score_thou, score_hund, score_tens, score_ones)
   begin
      int_char_code <= "110000"; -- space ????? ????

      if to_integer(unsigned(int_poschr_v)) = 2 then
         case to_integer(unsigned(int_poschr_h)) is
            when 2  => int_char_code <= "011100"; -- S
            when 3  => int_char_code <= "001100"; -- C
            when 4  => int_char_code <= "011000"; -- O
            when 5  => int_char_code <= "011011"; -- R
            when 6  => int_char_code <= "001110"; -- E
            when 7  => int_char_code <= "110000"; -- space
            when 8  => int_char_code <= "111110"; -- :
            when 9  => int_char_code <= "110000"; -- space

            -- ???? ?????
            when 10 => int_char_code <= std_logic_vector(to_unsigned(score_thou,6));
            -- ???? ????
            when 11 => int_char_code <= std_logic_vector(to_unsigned(score_hund,6));
            -- ???? ?????
            when 12 => int_char_code <= std_logic_vector(to_unsigned(score_tens,6));
            -- ???? ??????
            when 13 => int_char_code <= std_logic_vector(to_unsigned(score_ones,6));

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

end arc_txtgen_score;
