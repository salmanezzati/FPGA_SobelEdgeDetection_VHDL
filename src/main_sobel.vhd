--------------------------------------------------------------------------------
-- main_sobel.vhd
-- VHDL-Umsetzung von hdl/main_sobel.v
--
-- Nimmt ein 3x3-Fenster (72 Bit) ueber bus_in entgegen, legt es in drei
-- Zeilenregistern ab und gibt das Ergebnis des Sobel-Kerns auf bus_out aus.
--   data_strobe = '0' und bus_rw = '0' : Fenster uebernehmen (Write)
--   data_strobe = '0' und bus_rw = '1' : Ergebnis ausgeben  (Read)
--   data_strobe = '1'                  : Handshake zuruecksetzen
--
-- Wie im Original reagiert der Prozess auf BEIDE Taktflanken
-- (Verilog: always @(edge clk, negedge reset)). Das ist ein
-- Simulationsmodell; fuer eine Synthese muesste auf eine Flanke
-- umgestellt werden.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity main_sobel is
  port (
    bus_in      : in  std_logic_vector(71 downto 0);
    bus_out     : out std_logic_vector(7 downto 0);
    data_strobe : in  std_logic;   -- Steuerung Lesen/Schreiben
    bus_rw      : in  std_logic;   -- READ = '1', WRITE = '0'
    clk         : in  std_logic;
    reset       : in  std_logic    -- low-aktiv
  );
end entity main_sobel;

architecture behav of main_sobel is

  type row_t is array (0 to 2) of std_logic_vector(7 downto 0);

  -- 3x3-Speicher: rowN(k) = Bildzeile N des Fensters, Spalte k
  signal row1, row2, row3   : row_t;
  signal write_en, read_en  : std_logic := '0';
  signal bus_out_r          : std_logic_vector(7 downto 0) := (others => '0');
  signal out1               : std_logic_vector(7 downto 0);

begin

  s1 : entity work.core_sobel
    port map (
      p0 => row1(0), p1 => row1(1), p2 => row1(2),
      p3 => row2(0),                p5 => row2(2),
      p6 => row3(0), p7 => row3(1), p8 => row3(2),
      pix_out => out1
    );

  bus_out <= bus_out_r;

  process (clk, reset)
  begin
    if reset = '0' then
      read_en   <= '0';
      write_en  <= '0';
      bus_out_r <= x"FF";

    elsif rising_edge(clk) or falling_edge(clk) then

      if data_strobe = '0' and bus_rw = '0' and write_en = '0' then
        -- Fenster in den 3x3-Speicher schreiben (Bitreihenfolge wie im Original:
        -- {row1[0],row2[0],row3[0],row1[1],row2[1],row3[1],row1[2],row2[2],row3[2]})
        row1(0) <= bus_in(71 downto 64);
        row2(0) <= bus_in(63 downto 56);
        row3(0) <= bus_in(55 downto 48);
        row1(1) <= bus_in(47 downto 40);
        row2(1) <= bus_in(39 downto 32);
        row3(1) <= bus_in(31 downto 24);
        row1(2) <= bus_in(23 downto 16);
        row2(2) <= bus_in(15 downto 8);
        row3(2) <= bus_in(7 downto 0);
        write_en <= '1';

      elsif data_strobe = '0' and bus_rw = '1' and read_en = '0' then
        -- Ergebnis des Sobel-Kerns ausgeben
        bus_out_r <= out1;
        read_en   <= '1';

      elsif data_strobe = '1' then
        write_en <= '0';
        read_en  <= '0';
      end if;

    end if;
  end process;

end architecture behav;
