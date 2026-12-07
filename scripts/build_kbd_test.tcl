# Build the isolated keyboard diagnostic top for Nexys A7-100T.
# Run from the repository root: vivado -mode batch -source scripts/build_kbd_test.tcl
set root [file dirname [file dirname [file normalize [info script]]]]
set out [file join $root build kbd_test]
file mkdir $out
set rtl [glob -directory [file join $root rtl] *.sv]
set pkg [file join $root rtl penguin_pkg.sv]
read_verilog -sv $pkg
foreach f $rtl { if {$f ne $pkg} { read_verilog -sv $f } }
read_verilog -sv [file join $root rtl debug kbd_test_top.sv]
read_xdc [file join $root constr kbd_test.xdc]
synth_design -top kbd_test_top -part xc7a100tcsg324-1
opt_design
place_design
route_design
report_utilization -file [file join $out utilization.rpt]
report_timing_summary -file [file join $out timing.rpt]
foreach {check type} {Setup max Hold min} {
    set worst [get_timing_paths -delay_type $type -max_paths 1]
    if {[llength $worst] == 0 || [get_property SLACK $worst] < 0} {
        error "$check timing check failed. See $out/timing.rpt."
    }
}
write_bitstream -force [file join $out kbd_test.bit]
