# Erzeugt das Vivado-Projekt fuer die VHDL-Version der Sobel-Kantenerkennung.
# Aufruf (aus beliebigem Verzeichnis):
#   vivado -mode batch -source scripts/create_project.tcl
# oder in der Vivado-Tcl-Konsole:  source <Pfad>/scripts/create_project.tcl

set root [file normalize [file join [file dirname [info script]] ..]]
set proj_name sobel_vhdl
set proj_dir  [file join $root vivado]

# Bauteil ist fuer die reine Simulation unerheblich (Artix-7 als Platzhalter)
create_project $proj_name $proj_dir -part xc7a35tcpg236-1 -force
set_property target_language VHDL [current_project]
set_property simulator_language VHDL [current_project]

# Design-Quellen
add_files -fileset sources_1 [glob [file join $root src *.vhd]]
set_property file_type {VHDL 2008} [get_files -of_objects [get_filesets sources_1] *.vhd]
set_property top core_sobel [get_filesets sources_1]

# Simulationsquellen und Eingabedaten
add_files -fileset sim_1 [list \
  [file join $root sim testbench_sobel.vhd] \
  [file join $root sim top.vhd] \
  [file join $root data data1.txt]]
set_property file_type {VHDL 2008} [get_files -of_objects [get_filesets sim_1] *.vhd]
set_property top top [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

# Simulation laeuft bis zum Ende (Testbench beendet sich selbst nach ca. 9,17 ms)
set_property -name {xsim.simulate.runtime} -value {-all} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "Projekt erstellt: [file join $proj_dir $proj_name.xpr]"
