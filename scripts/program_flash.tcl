# Write the game into the Nexys A7-100T's QSPI flash, so the board starts the
# game by itself after power on (no computer needed at the demo).
# Run from the repository root:
#   vivado -mode batch -nojournal -nolog -source scripts/program_flash.tcl -tclargs build/arena_top.bit
# Then set jumper JP1 to QSPI and press PROG (or power cycle). About 1-2 minutes.
# To go back to a normal JTAG download, use scripts/program.tcl as before.
set bit [file normalize [lindex $argv 0]]
if {![file exists $bit]} { error "bitstream not found: $bit" }
set root [file dirname [file dirname [file normalize [info script]]]]
set bin [file join $root build arena_top_flash.bin]
file mkdir [file dirname $bin]

# Flash image: the bitstream from address 0 of the 16 MB S25FL128S.
write_cfgmem -force -format bin -size 16 -interface SPIx1 -loadbit "up 0x0 $bit" -file $bin

open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7a100t*] 0]
current_hw_device $dev
refresh_hw_device -update_hw_probes false $dev
set part [lindex [get_cfgmem_parts {s25fl128sxxxxxx0-spi-x1_x2_x4}] 0]
set mem [create_hw_cfgmem -hw_device $dev $part]
set_property PROGRAM.BLANK_CHECK  0 $mem
set_property PROGRAM.ERASE        1 $mem
set_property PROGRAM.CFG_PROGRAM  1 $mem
set_property PROGRAM.VERIFY       1 $mem
set_property PROGRAM.CHECKSUM     0 $mem
set_property PROGRAM.ADDRESS_RANGE {use_file} $mem
set_property PROGRAM.FILES [list $bin] $mem
set_property PROGRAM.PRM_FILE {} $mem
set_property PROGRAM.UNUSED_PIN_TERMINATION {pull-none} $mem
# The FPGA is loaded with a small helper design that talks to the flash.
create_hw_bitstream -hw_device $dev [get_property PROGRAM.HW_CFGMEM_BITFILE $dev]
program_hw_devices $dev
refresh_hw_device $dev
program_hw_cfgmem -hw_cfgmem $mem
# Start the game now as well (the helper design replaced it).
set_property PROGRAM.FILE $bit $dev
program_hw_devices $dev
close_hw_manager
puts "Flash written from $bit. Set JP1 to QSPI so the board boots the game."
