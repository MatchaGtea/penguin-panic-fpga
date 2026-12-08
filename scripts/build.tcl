# Vivado batch build (Windows or Linux), run from the repository root:
#   vivado -mode batch -source scripts/build.tcl
set root [file dirname [file dirname [file normalize [info script]]]]
set out [file join $root build]
file mkdir $out
set rtl [glob -directory [file join $root rtl] *.sv]
set pkg [file join $root rtl penguin_pkg.sv]
read_verilog -sv $pkg
foreach f $rtl { if {$f ne $pkg} { read_verilog -sv $f } }
foreach f [glob -directory [file join $root mem] *.mem] { read_mem $f }
read_xdc [file join $root constr nexys_a7_100t.xdc]
# A missing .mem file is only a warning by default and gives blank pictures.
set_msg_config -id {[Synth 8-4445]} -new_severity ERROR
synth_design -top arena_top -part xc7a100tcsg324-1
opt_design
place_design
# Copies high fan-out nets (map_id, ROM address) to shorten their routes.
phys_opt_design
route_design
report_utilization -file [file join $out utilization.rpt]
report_timing_summary -file [file join $out timing.rpt]
# Setup (max) and hold (min) are checked one at a time: one path, one number.
foreach {check type} {Setup max Hold min} {
    set worst [get_timing_paths -delay_type $type -max_paths 1]
    if {[llength $worst] == 0 || [get_property SLACK $worst] < 0} {
        error "$check timing check failed. See build/timing.rpt."
    }
}
write_bitstream -force [file join $out arena_top.bit]
