# Create a normal Vivado project for the GUI (demo, schematic, device view).
# Run from the repository root:
#   vivado -mode batch -source scripts/create_project.tcl
# then open vivado/penguin_panic.xpr. The project points at the files in rtl/,
# mem/ and constr/ (no copies), so it always uses the current code.
set root [file dirname [file dirname [file normalize [info script]]]]
create_project penguin_panic [file join $root vivado] -part xc7a100tcsg324-1 -force
add_files -norecurse [glob -directory [file join $root rtl] *.sv]
add_files -norecurse [glob -directory [file join $root mem] *.mem]
add_files -fileset constrs_1 -norecurse [file join $root constr nexys_a7_100t.xdc]
set_property top arena_top [current_fileset]
# Same flow as scripts/build.tcl, which needs phys_opt_design to meet timing.
set_property STEPS.PHYS_OPT_DESIGN.IS_ENABLED true [get_runs impl_1]
update_compile_order -fileset sources_1
close_project
