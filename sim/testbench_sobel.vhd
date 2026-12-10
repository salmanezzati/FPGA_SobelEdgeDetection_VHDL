--------------------------------------------------------------------------------
-- testbench_sobel.vhd   (VHDL-2008)
-- VHDL-Umsetzung von hdl/testbench_sobel.v
--
-- 1. Liest 640 x 480 Pixel (eine Dezimalzahl je Zeile) aus data1.txt und
--    schreibt sie in mem_sobel.
-- 2. Holt 304964 (= 478 * 638) 3x3-Fenster aus mem_sobel, gibt sie an
--    main_sobel weiter und schreibt jedes Ergebnis in result_img.txt.
--
-- Die drei always-Bloecke des Originals treiben teils dieselben Signale
-- (mem_data_strobe, bus_rw, ...). In VHDL waere das ein Mehrfachtreiber,
-- deshalb sind sie hier in einem Prozess in derselben Reihenfolge
-- zusammengefasst (letzte Zuweisung gewinnt, wie bei Verilog-NBA).
--
-- Ergaenzung gegenueber dem Original: Mit STOP_AT_END = true endet die
-- Simulation nach dem ersten vollstaendigen Durchlauf. Das Verilog-Original
-- hat kein $finish und wuerde endlos weiterlaufen.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity testbench_sobel is
  generic (
    DATA_FILE   : string  := "data1.txt";
    RESULT_FILE : string  := "result_img.txt";
    STOP_AT_END : boolean := true
  );
  port (
    mem_bus_in      : out std_logic_vector(7 downto 0);
    mem_bus_out     : in  std_logic_vector(71 downto 0);
    mem_data_strobe : out std_logic;
    mem_bus_rw      : out std_logic;
    bus_in          : out std_logic_vector(71 downto 0);
    bus_out         : in  std_logic_vector(7 downto 0);
    data_strobe     : out std_logic;
    bus_rw          : out std_logic;
    clk             : out std_logic;
    reset           : out std_logic
  );
end entity testbench_sobel;

architecture sim of testbench_sobel is

  constant N_WINDOWS : natural := 304964;   -- 478 * 638 gueltige 3x3-Fenster

  -- Startwerte entsprechen dem initial-Block des Originals
  signal clk_i             : std_logic := '0';
  signal reset_i           : std_logic := '1';
  signal mem_bus_in_i      : std_logic_vector(7 downto 0)  := (others => '0');
  signal bus_in_i          : std_logic_vector(71 downto 0) := (others => '0');
  signal mem_data_strobe_i : std_logic := '1';
  signal mem_bus_rw_i      : std_logic := '0';
  signal data_strobe_i     : std_logic := '1';
  signal bus_rw_i          : std_logic := '0';
  signal row               : natural range 0 to 511  := 0;   -- reg [8:0]
  signal col               : natural range 0 to 1023 := 0;   -- reg [9:0]
  signal count1, count2    : natural range 0 to 524287 := 0; -- reg [18:0]

  file datafile : text open read_mode  is DATA_FILE;
  file result   : text open write_mode is RESULT_FILE;

begin

  mem_bus_in      <= mem_bus_in_i;
  bus_in          <= bus_in_i;
  mem_data_strobe <= mem_data_strobe_i;
  mem_bus_rw      <= mem_bus_rw_i;
  data_strobe     <= data_strobe_i;
  bus_rw          <= bus_rw_i;
  clk             <= clk_i;
  reset           <= reset_i;

  -- Takt: Periode 10 ns
  clk_gen : process
  begin
    wait for 5 ns;
    clk_i <= not clk_i;
  end process;

  -- Reset: low von 5 ns bis 25 ns
  rst_gen : process
  begin
    reset_i <= '1';
    wait for 5 ns;
    reset_i <= '0';
    wait for 20 ns;
    reset_i <= '1';
    wait;
  end process;

  stim : process (clk_i)
    variable rd_line   : line;
    variable wr_line   : line;
    variable rd_ok     : boolean;
    variable pix       : integer;
    variable done      : boolean := false;
    variable pending   : boolean := false;  -- Ergebnis an naechster Flanke schreiben

    -- entspricht $fscanf(datafile, "%d\n", mem_bus_in):
    -- naechste Zahl lesen; am Dateiende bleibt der alte Wert erhalten
    procedure read_pixel is
    begin
      loop
        if rd_line /= null and rd_line'length > 0 then
          read(rd_line, pix, rd_ok);
          if rd_ok then
            mem_bus_in_i <= std_logic_vector(to_unsigned(pix mod 256, 8));
            return;
          end if;
          deallocate(rd_line);
        end if;
        exit when endfile(datafile);
        readline(datafile, rd_line);
      end loop;
    end procedure;

    -- entspricht $fwrite(result, "%d\n", bus_out): rechtsbuendig, 3 Stellen
    procedure write_result (v : std_logic_vector(7 downto 0)) is
    begin
      if is_x(v) then
        write(wr_line, string'("  x"));
      else
        write(wr_line, to_integer(unsigned(v)), right, 3);
      end if;
      writeline(result, wr_line);
    end procedure;

  begin
    if rising_edge(clk_i) or falling_edge(clk_i) then

      -- Ergebnis eine Halbperiode nach der Leseflanke abtasten (siehe Block 3)
      if pending then
        write_result(bus_out);
        pending := false;
      end if;

      ---------------------------------------------------------------- Block 1
      -- Bilddaten in den Speicher laden
      if reset_i = '1' then
        if mem_bus_rw_i = '0' then
          if clk_i = '1' then
            mem_data_strobe_i <= '1';
            if row /= 480 then
              if col /= 640 then
                read_pixel;
                col <= col + 1;
              else
                read_pixel;
                col <= 1;
                row <= row + 1;
              end if;
            else
              mem_bus_rw_i <= '1';
              row <= 0;
              col <= 0;
            end if;
          else
            mem_data_strobe_i <= '0';
          end if;
        end if;
      end if;

      ---------------------------------------------------------------- Block 2
      -- 3x3-Fenster vom Speicher an main_sobel weitergeben
      if mem_bus_rw_i = '1' then
        if bus_rw_i = '0' then
          if clk_i = '1' then
            if count1 /= N_WINDOWS then
              bus_in_i <= mem_bus_out;
              count1   <= count1 + 1;
              bus_rw_i <= '1';
            else
              count1   <= 0;
              bus_rw_i <= '1';
            end if;
            mem_data_strobe_i <= '1';
            data_strobe_i     <= '1';
          else
            data_strobe_i <= '0';
          end if;
        end if;
      end if;

      ---------------------------------------------------------------- Block 3
      -- Ergebnis von main_sobel lesen und in die Datei schreiben
      if mem_bus_rw_i = '1' then
        if bus_rw_i = '1' then
          if clk_i = '1' then
            if count2 /= N_WINDOWS then
              -- Im Original liest $fwrite bus_out an derselben Flanke, an der
              -- main_sobel bus_out per blockierender Zuweisung neu setzt
              -- (Wettlauf). Vivado wertet dabei zuerst main_sobel aus. Damit
              -- das VHDL-Modell deterministisch dasselbe Ergebnis liefert, wird
              -- der Wert an der folgenden Flanke geschrieben.
              pending  := true;
              count2   <= count2 + 1;
              bus_rw_i <= '0';
            else
              mem_bus_rw_i <= '0';
              bus_rw_i     <= '0';
              count2       <= 0;
              done := true;
            end if;
          else
            mem_data_strobe_i <= '0';
            data_strobe_i     <= '0';
          end if;
        end if;
      end if;

      if done and STOP_AT_END and not pending then
        file_close(result);
        report "Simulation beendet: " & integer'image(N_WINDOWS) &
               " Ergebnispixel in " & RESULT_FILE & " geschrieben." severity note;
        std.env.stop;   -- haelt die Simulation an (GUI bleibt offen)
      end if;

    end if;
  end process;

end architecture sim;
