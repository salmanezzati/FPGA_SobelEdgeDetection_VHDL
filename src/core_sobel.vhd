--------------------------------------------------------------------------------
-- core_sobel.vhd
-- VHDL-Umsetzung von hdl/core_sobel.v
--
-- Kombinatorischer Sobel-Kern fuer ein 3x3-Fenster:
--      p0 p1 p2
--      p3 -- p5
--      p6 p7 p8
--   gx  = (p2-p0) + 2*(p5-p3) + (p8-p6)
--   gy  = (p0-p6) + 2*(p1-p7) + (p2-p8)
--   out = min(|gx| + |gy|, 255)
-- Rechenbreite 11 Bit (vorzeichenbehaftet), wie im Verilog-Original.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity core_sobel is
  port (
    p0, p1, p2, p3, p5, p6, p7, p8 : in  std_logic_vector(7 downto 0);  -- 8-Bit-Pixel
    pix_out                        : out std_logic_vector(7 downto 0)   -- 8-Bit-Ergebnis ("out" ist in VHDL reserviert)
  );
end entity core_sobel;

architecture rtl of core_sobel is

  -- 8 Bit vorzeichenlos -> 11 Bit vorzeichenbehaftet (Nullerweiterung)
  function ext11 (p : std_logic_vector(7 downto 0)) return signed is
  begin
    return signed(resize(unsigned(p), 11));
  end function;

  signal gx, gy         : signed(10 downto 0);    -- max. |255*4|, plus Vorzeichen
  signal abs_gx, abs_gy : signed(10 downto 0);
  signal sum            : unsigned(10 downto 0);  -- max. 255*8, ohne Vorzeichen

begin

  -- Sobel-Maske horizontal / vertikal
  gx <= (ext11(p2) - ext11(p0)) + shift_left(ext11(p5) - ext11(p3), 1) + (ext11(p8) - ext11(p6));
  gy <= (ext11(p0) - ext11(p6)) + shift_left(ext11(p1) - ext11(p7), 1) + (ext11(p2) - ext11(p8));

  -- Betrag ueber Zweierkomplement (~x + 1)
  abs_gx <= (not gx) + 1 when gx(10) = '1' else gx;
  abs_gy <= (not gy) + 1 when gy(10) = '1' else gy;

  sum <= unsigned(abs_gx) + unsigned(abs_gy);

  -- Saettigung auf 255
  pix_out <= x"FF" when sum(10 downto 8) /= "000" else std_logic_vector(sum(7 downto 0));

end architecture rtl;
