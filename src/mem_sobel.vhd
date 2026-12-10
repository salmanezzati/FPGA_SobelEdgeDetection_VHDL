--------------------------------------------------------------------------------
-- mem_sobel.vhd
-- VHDL-Umsetzung von hdl/mem_sobel.v
--
-- Bildspeicher 640 x 480 x 8 Bit (307200 Byte).
--   Write-Phase (mem_bus_rw = '0'): Pixel zeilenweise ueber mem_bus_in ablegen.
--   Read-Phase  (mem_bus_rw = '1'): Speicher mit einem 3x3-Fenster abtasten und
--                                   jedes Fenster als 72-Bit-Wort ausgeben.
--
-- Wie im Original reagiert der Prozess auf beide Taktflanken; der Speicher
-- ist eine Prozessvariable (Simulationsmodell, nicht fuer Synthese gedacht).
-- Zugriffe ausserhalb des Speichers liefern wie in Verilog "X" bzw. werden
-- beim Schreiben ignoriert.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mem_sobel is
  port (
    mem_bus_in      : in  std_logic_vector(7 downto 0);
    mem_bus_out     : out std_logic_vector(71 downto 0);
    mem_data_strobe : in  std_logic;   -- Steuerung Lesen/Schreiben
    mem_bus_rw      : in  std_logic;   -- READ = '1', WRITE = '0'
    clk             : in  std_logic;
    reset           : in  std_logic    -- low-aktiv
  );
end entity mem_sobel;

architecture behav of mem_sobel is

  constant ROWS : natural := 480;
  constant COLS : natural := 640;

  signal mem_bus_out_r : std_logic_vector(71 downto 0) := (others => '0');

begin

  mem_bus_out <= mem_bus_out_r;

  process (clk, reset)
    type mem_t is array (0 to ROWS - 1, 0 to COLS - 1) of std_logic_vector(7 downto 0);
    variable mem      : mem_t;
    variable row      : natural range 0 to 511  := 0;   -- reg [8:0]
    variable col      : natural range 0 to 1023 := 0;   -- reg [9:0]
    variable write_en : std_logic := '0';
    variable read_en  : std_logic := '0';

    -- Lesen mit Bereichspruefung (ausserhalb -> "X", wie in Verilog)
    impure function px (r, c : natural) return std_logic_vector is
    begin
      if r < ROWS and c < COLS then
        return mem(r, c);
      else
        return "XXXXXXXX";
      end if;
    end function;

  begin
    if reset = '0' then
      row      := 0;
      col      := 0;
      read_en  := '0';
      write_en := '0';
      for r in 0 to ROWS - 1 loop          -- gesamten Speicher loeschen
        for c in 0 to COLS - 1 loop
          mem(r, c) := (others => '0');
        end loop;
      end loop;
      mem_bus_out_r <= (others => '0');

    elsif rising_edge(clk) or falling_edge(clk) then

      if mem_data_strobe = '0' and mem_bus_rw = '0' and write_en = '0' then
        -- Pixel schreiben
        if row < ROWS and col < COLS then
          mem(row, col) := mem_bus_in;
        end if;
        if row /= ROWS then
          if col /= COLS - 1 then
            col := col + 1;
          else
            row := row + 1;
            col := 0;
          end if;
        else
          row := 0;
          col := 0;
        end if;
        write_en := '1';

      elsif mem_data_strobe = '0' and mem_bus_rw = '1' and read_en = '0' then
        -- 3x3-Fenster lesen und den Speicher spaltenweise abtasten
        if row /= ROWS - 2 then
          if col /= COLS - 2 then
            mem_bus_out_r <= px(row, col)     & px(row + 1, col)     & px(row + 2, col)     &
                             px(row, col + 1) & px(row + 1, col + 1) & px(row + 2, col + 1) &
                             px(row, col + 2) & px(row + 1, col + 2) & px(row + 2, col + 2);
            read_en := '1';
            col     := col + 1;
          else
            mem_bus_out_r <= px(row + 1, 0) & px(row + 2, 0) & px(row + 3, 0) &
                             px(row + 1, 1) & px(row + 2, 1) & px(row + 3, 1) &
                             px(row + 1, 2) & px(row + 2, 2) & px(row + 3, 2);
            col     := 1;
            read_en := '1';
            row     := row + 1;
          end if;
        end if;

      elsif mem_data_strobe = '1' then
        write_en := '0';
        read_en  := '0';
      end if;

    end if;
  end process;

end architecture behav;
