--------------------------------------------------------------------------------
-- top.vhd   (Simulations-Top, VHDL-Umsetzung von hdl/Top.v)
-- Verbindet Testbench, Bildspeicher (mem_sobel) und Sobel-Steuerung (main_sobel).
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity top is
end entity top;

architecture struct of top is
  signal bus_out, mem_bus_in                         : std_logic_vector(7 downto 0);
  signal bus_in, mem_bus_out                         : std_logic_vector(71 downto 0);
  signal clk, reset, data_strobe, bus_rw             : std_logic;
  signal mem_data_strobe, mem_bus_rw                 : std_logic;
begin

  testbench_sobel_ins : entity work.testbench_sobel
    port map (
      mem_bus_in      => mem_bus_in,
      mem_bus_out     => mem_bus_out,
      mem_data_strobe => mem_data_strobe,
      mem_bus_rw      => mem_bus_rw,
      bus_in          => bus_in,
      bus_out         => bus_out,
      data_strobe     => data_strobe,
      bus_rw          => bus_rw,
      clk             => clk,
      reset           => reset
    );

  mem_sobel_ins : entity work.mem_sobel
    port map (
      mem_bus_in      => mem_bus_in,
      mem_bus_out     => mem_bus_out,
      mem_data_strobe => mem_data_strobe,
      mem_bus_rw      => mem_bus_rw,
      clk             => clk,
      reset           => reset
    );

  main_sobel_ins : entity work.main_sobel
    port map (
      bus_in      => bus_in,
      bus_out     => bus_out,
      data_strobe => data_strobe,
      bus_rw      => bus_rw,
      clk         => clk,
      reset       => reset
    );

end architecture struct;
