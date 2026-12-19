#=============================================================================
# QuestaSim do file - elevator controller
# Usage (from the folder that has the .sv files):
#     vsim -do run.do          (GUI)
#     vsim -c -do run.do       (command line, no waves)
#=============================================================================

# ---------------- clean + create library ----------------
quit -sim
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

# ---------------- compile ----------------
vlog -sv +acc rtl/elv_fsm.sv
vlog -sv +acc rtl/elv_controller.sv
vlog -sv +acc tb/elv_tb.sv

# ---------------- simulate ----------------
vsim -voptargs=+acc work.tb_elevator
do wave.do

run -all

if {![batch_mode]} { wave zoom full }
