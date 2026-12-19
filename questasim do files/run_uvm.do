#=============================================================================
# QuestaSim do file - UVM environment for the elevator controller
# Put this file with the design + verification files, then:
#     vsim -do run_uvm.do          (GUI)
#     vsim -c -do run_uvm.do       (command line)
#=============================================================================
# test to run (any test of uvm_env/elv_tests.sv, e.g. elv_door_test), and its seed
set TEST elv_test
set SEED 1

quit -sim
if {[file exists work]} { vdel -lib work -all }
vlib work
vmap work work

# compile order: interface -> design -> package (classes) -> top
vlog -sv +acc +incdir+uvm_env uvm_env/elv_if.sv

# design compiled WITH code coverage
#   b = branch, c = condition, e = expression, s = statement, f = FSM, t = toggle
vlog -sv +acc +cover=bcesft rtl/elv_fsm.sv rtl/elv_controller.sv

vlog -sv +acc +incdir+uvm_env uvm_env/elv_pkg.sv
vlog -sv +acc +incdir+uvm_env uvm_env/elv_tb_top.sv

# simulate (code + functional coverage), save the run log,
# and stop (don't quit) at $finish so the coverage commands below still run
vsim -voptargs=+acc -coverage -onfinish stop -sv_seed $SEED \
     -l uvm_run_log.txt \
     work.tb_top +UVM_TESTNAME=$TEST +UVM_VERBOSITY=UVM_LOW

do wave_uvm.do

run -all

# ---------------- coverage ----------------
coverage save uvm_cov.ucdb
vcover report -details -output uvm_cov_report.txt uvm_cov.ucdb
echo "coverage database : uvm_cov.ucdb"
echo "coverage report   : uvm_cov_report.txt"
echo "simulation log    : uvm_run_log.txt"

# ---------------- Python reference model ----------------
# the scoreboard wrote stim_log.txt (presses) and rtl_stops.txt (stops);
# the model predicts the stops from the presses and compares the order per car
set PYTHON   "C:/Users/LENOVO/AppData/Local/Python/pythoncore-3.15-64/python.exe"   ;# full path, forward slashes
set PY_MODEL refrence_model/elv_ref_model.py

echo "==================== REFERENCE MODEL CHECK ===================="
if {[catch {exec $PYTHON $PY_MODEL stim_log.txt rtl_stops.txt} result]} {
    echo $result
    echo "REFERENCE MODEL : FAIL"
} else {
    echo $result
    echo "REFERENCE MODEL : PASS"
}
echo "==============================================================="

if {![batch_mode]} { wave zoom full }
