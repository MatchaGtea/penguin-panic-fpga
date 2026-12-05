# Usage: vivado -mode batch -source build.tcl
set root [file dirname [file normalize [info script]]]
set out [file join $root build]
file mkdir $out
read_verilog -sv [glob -directory [file join $root rtl] *.sv]
read_mem [file join $root rtl arctic_scene.mem]
read_xdc [file join $root rtl Nexys-A7-100T.xdc]
synth_design -top arena_top -part xc7a100tcsg324-1
opt_design
place_design
route_design
report_utilization -file [file join $out utilization.rpt]
report_timing_summary -file [file join $out timing.rpt]
set worst [get_timing_paths -delay_type min_max -max_paths 1]
if {[llength $worst] == 0 || [get_property SLACK $worst] < 0} {
    error "Timing check failed. See build/timing.rpt."
}
write_bitstream -force [file join $out arena_top.bit]
