# Vivado Optimization Script for ECDSA Project
# Source this in your Vivado project: source vivado_optimize.tcl

puts "=========================================="
puts "Applying Advanced Optimization Settings"
puts "=========================================="

# ==========================================
# SYNTHESIS OPTIMIZATIONS
# ==========================================

# Use high-performance synthesis strategy
set_property strategy Flow_PerfOptimized_high [get_runs synth_1]

# Enable retiming for better timing
set_property STEPS.SYNTH_DESIGN.ARGS.RETIMING true [get_runs synth_1]
puts "✓ Enabled retiming"

# Flatten hierarchy for better cross-module optimization
set_property STEPS.SYNTH_DESIGN.ARGS.FLATTEN_HIERARCHY rebuilt [get_runs synth_1]
puts "✓ Set hierarchy flattening to 'rebuilt'"

# Enable resource sharing
set_property STEPS.SYNTH_DESIGN.ARGS.RESOURCE_SHARING on [get_runs synth_1]
puts "✓ Enabled resource sharing"

# Optimize FSM encoding for speed
set_property STEPS.SYNTH_DESIGN.ARGS.FSM_EXTRACTION one_hot [get_runs synth_1]
puts "✓ Set FSM encoding to one-hot"

# Control optimization effort
set_property STEPS.SYNTH_DESIGN.ARGS.DIRECTIVE PerformanceOptimized [get_runs synth_1]
puts "✓ Set synthesis directive to PerformanceOptimized"

# ==========================================
# IMPLEMENTATION OPTIMIZATIONS
# ==========================================

# Use aggressive implementation strategy
set_property strategy Performance_ExplorePostRoutePhysOpt [get_runs impl_1]
puts "✓ Set implementation strategy to Performance_ExplorePostRoutePhysOpt"

# Enable all physical optimization stages
set_property STEPS.OPT_DESIGN.IS_ENABLED true [get_runs impl_1]
set_property STEPS.PHYS_OPT_DESIGN.IS_ENABLED true [get_runs impl_1]
set_property STEPS.POST_ROUTE_PHYS_OPT_DESIGN.IS_ENABLED true [get_runs impl_1]
puts "✓ Enabled all physical optimization stages"

# Set aggressive directives for each stage
set_property STEPS.OPT_DESIGN.ARGS.DIRECTIVE ExploreArea [get_runs impl_1]
set_property STEPS.PLACE_DESIGN.ARGS.DIRECTIVE ExtraPostPlacementOpt [get_runs impl_1]
set_property STEPS.PHYS_OPT_DESIGN.ARGS.DIRECTIVE AggressiveExplore [get_runs impl_1]
set_property STEPS.ROUTE_DESIGN.ARGS.DIRECTIVE AggressiveExplore [get_runs impl_1]
set_property STEPS.POST_ROUTE_PHYS_OPT_DESIGN.ARGS.DIRECTIVE AggressiveExplore [get_runs impl_1]
puts "✓ Set aggressive directives for all implementation stages"

# ==========================================
# TIMING CONSTRAINTS (if not already in XDC)
# ==========================================

# You can add timing exceptions here if needed
# Uncomment and modify as needed:

# # Multicycle paths for complex state transitions
# set_multicycle_path -setup 2 -from [get_cells -hier -filter {NAME =~ *state_q_reg*}]

# # False paths from reset
# set_false_path -from [get_ports resetn]

puts "=========================================="
puts "Optimization settings applied!"
puts "Run synthesis and implementation to see improvements"
puts "=========================================="

# ==========================================
# OPTIONAL: Run synthesis and implementation
# ==========================================

# Uncomment to auto-run after sourcing this script:
# launch_runs synth_1
# wait_on_run synth_1
# launch_runs impl_1 -to_step write_bitstream
# wait_on_run impl_1

# ==========================================
# REPORTING COMMANDS (run after implementation)
# ==========================================

# After implementation completes, run these to analyze:
# open_run impl_1
# report_timing_summary -file timing_summary.rpt
# report_utilization -hierarchical -file utilization_hierarchical.rpt
# report_design_analysis -timing -max_paths 10 -file design_analysis.rpt
# report_high_fanout_nets -timing -max_nets 25 -file high_fanout.rpt
