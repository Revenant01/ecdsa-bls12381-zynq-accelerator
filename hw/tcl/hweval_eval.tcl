# Non-project synth+impl of one hweval top; prints area and Fmax.
# vivado -mode batch -source tcl/hweval_eval.tcl -tclargs <adder|modadder|montgomery|ec_adder|ec_mult|calc_ecdsa|ecdsa> [period_ns] [part] [outdir]
set name   [lindex $argv 0]
set period [expr {[llength $argv] > 1 ? [lindex $argv 1] : 5.0}]
set part   [expr {[llength $argv] > 2 ? [lindex $argv 2] : "xc7a100tcsg324-1"}]  ;# Zynq part is not installed in the VM; Artix-7 fabric proxy
set hw     [file normalize [file dirname [info script]]/..]
set root   [expr {[llength $argv] > 3 ? [lindex $argv 3] : "$hw/reports/eval_${part}_${period}ns"}]
set A rtl/adder/modadder.v; set M rtl/montgomery/montgomery.v; set E rtl/ec/ec_adder_v3.v
array set SRC [list \
  adder      {rtl/adder/adder.v} \
  modadder   [list rtl/adder/adder.v $A] \
  montgomery [list rtl/adder/adder.v $A $M] \
  ec_adder   [list rtl/adder/adder.v $A $M $E] \
  ec_mult    [list rtl/adder/adder.v $A $M $E rtl/ec/ec_mult.v] \
  calc_ecdsa [list rtl/adder/adder.v $A $M $E rtl/ec/ec_mult.v rtl/top/calc_ecdsa.v] \
  ecdsa      [list rtl/adder/adder.v $A $M $E rtl/ec/ec_mult.v rtl/top/calc_ecdsa.v rtl/top/ecdsa.v]]
# calc_ecdsa (verification core) and ecdsa (core + CSR/DMA glue) have no hweval wrapper: synthesized as the top itself
set top [expr {$name in {calc_ecdsa ecdsa} ? $name : "hweval_$name"}]
set out $root/$name; file mkdir $out
foreach f [lsort -unique $SRC($name)] { read_verilog $hw/$f }
if {$name ni {calc_ecdsa ecdsa}} { read_verilog [lindex [glob -directory $hw rtl/*/hweval_$name.v] 0] }
synth_design -top $top -part $part -mode out_of_context
create_clock -period $period -name clk [get_ports clk]
# pull LUT/FF/DSP/BRAM out of a utilization report
proc area {} {
  set r [report_utilization -return_string]
  foreach {k re} {LUT {Slice LUTs\*?\s*\|\s*(\d+)} FF {Slice Registers\s*\|\s*(\d+)} DSP {DSPs\s*\|\s*(\d+)} BRAM {Block RAM Tile\s*\|\s*([\d.]+)}} {
    regexp $re $r -> v($k)
  }
  return "LUT=$v(LUT) FF=$v(FF) DSP=$v(DSP) BRAM=$v(BRAM)"
}
proc timing {period} {
  set wns [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
  return "WNS=$wns ns, Fmax=[format %.1f [expr {1000.0/($period-$wns)}]] MHz"
}
report_utilization -file $out/util_synth.rpt
set synth_area [area]; set synth_time [timing $period]
opt_design; place_design; phys_opt_design; route_design; phys_opt_design
report_utilization    -file $out/util_impl.rpt
report_timing_summary -file $out/timing_impl.rpt
report_timing -max_paths 5 -file $out/critical_paths.rpt
# Worst setup slack into each register group (C_reg, add_b_reg, ...): shows paths that the
# top-5 report hides behind one dominant group.
set fh [open $out/endpoints.txt w]
puts $fh [format "%-55s %9s %7s" "register group" "slack_ns" "levels"]
set groups {}
foreach c [get_cells -hier -filter {IS_SEQUENTIAL}] { lappend groups [regsub {_reg.*$} $c ""] }
foreach g [lsort -unique $groups] {
  set cells [get_cells -hier -filter "IS_SEQUENTIAL && NAME =~ ${g}_reg*"]
  if {![llength $cells]} continue
  set p [get_timing_paths -setup -max_paths 1 -to $cells]
  if {[llength $p]} { puts $fh [format "%-55s %9.3f %7d" $g [get_property SLACK $p] [get_property LOGIC_LEVELS $p]] }
}
close $fh
set fh [open $out/summary.txt w]
puts $fh "top:    $top\npart:   $part\nclock:  $period ns\n"
puts $fh "synth:  [area]\n        $synth_time"
puts $fh "impl:   [area]\n        [timing $period]"
close $fh
puts [read [open $out/summary.txt]]
