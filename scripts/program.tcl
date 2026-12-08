# Program the Nexys A7-100T over the PROG/UART USB cable (volatile, lost on power off).
# Run from the repository root:
#   vivado -mode batch -nojournal -nolog -source scripts/program.tcl -tclargs build/arena_top.bit
set bit [file normalize [lindex $argv 0]]
if {![file exists $bit]} { error "bitstream not found: $bit" }
open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7a100t*] 0]
current_hw_device $dev
set_property PROGRAM.FILE $bit $dev
program_hw_devices $dev
close_hw_manager
puts "Programmed $bit"
