---------------------------------------------------
-- 64 × 8 × 8 Character generator  \ Amos Zaslavsky
---------------------------------------------------
-- 64 characters × 8 pixels × 8 pixels = 4096 bits
-- Stored in a ROM (LPM_ROM) initialized from CHRGEN8.MIF
---------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library lpm;
use lpm.lpm_components.all;

entity chrgen8 is
   port (
      clk       : in  std_logic;
      char_code : in  std_logic_vector(5 downto 0); -- 6-bit char code
      pospix_v  : in  std_logic_vector(2 downto 0); -- row inside char (0–7)
      pospix_h  : in  std_logic_vector(2 downto 0); -- col inside char (0–7)
      dout      : out std_logic                     -- 1 = pixel on, 0 = off
   );
end chrgen8;

architecture arc_chrgen8 of chrgen8 is
   signal internal_rom_address : std_logic_vector(11 downto 0);
   signal internal_rom_data    : std_logic_vector(0 downto 0);
begin

   -- Address in ROM = [char_code (6 bits) & row (3 bits) & col (3 bits)]
   internal_rom_address <= char_code & pospix_v & pospix_h;

   -- Instantiate ROM block
   r1: lpm_rom
      generic map (
         lpm_width           => 1,                -- each entry is 1 bit (pixel on/off)
         lpm_numwords        => 4096,             -- 64 × 8 × 8
         lpm_outdata         => "REGISTERED",     -- output registered
         lpm_address_control => "UNREGISTERED",   -- address combinational
         lpm_file            => "chrgen8.mif",    -- MIF file with font data
         lpm_widthad         => 12                -- 12-bit address
      )
      port map (
         address  => internal_rom_address,
         outclock => clk,
         q        => internal_rom_data
      );

   -- Convert vector to std_logic
   dout <= internal_rom_data(0);

end arc_chrgen8;
