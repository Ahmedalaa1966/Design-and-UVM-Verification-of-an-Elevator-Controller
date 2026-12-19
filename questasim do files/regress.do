#=============================================================================
# QuestaSim regression - runs the tests in TESTS, one after the other
#     vsim -do regress.do               (GUI)
#     vsim -c -do regress.do            (batch, no GUI - quits at the end)
#     make regress / make fresh         (from the Makefile, SEED=n optional)
# Logs, coverage and the summary are written to the folder logs/
#=============================================================================

# ---------------- settings ----------------
set PYTHON   "C:/Users/LENOVO/AppData/Local/Python/pythoncore-3.15-64/python.exe"
set PY_MODEL refrence_model/elv_ref_model.py

# tests to run (one seed each). To run more, add them to the list.
# available: elv_reset_test elv_first_response_test elv_on_the_way_test elv_priority_test
#            elv_dispatcher_test elv_request_test elv_random_test elv_dense_test elv_corner_test
set TESTS {elv_reset_test elv_first_response_test elv_on_the_way_test elv_priority_test
           elv_dispatcher_test elv_request_test elv_random_test elv_dense_test elv_corner_test}
#set TESTS {elv_reset_test}

# seed: the Makefile can pass it (make regress SEED=3), otherwise 1
if {![info exists SEED]} { set SEED 1 }

# ---------------- compile ----------------
quit -sim
if {[file exists work]} { vdel -lib work -all }
vlib work
#file delete -force logs                             ;# no old logs / coverage from earlier runs (or use: make clean)
file mkdir logs

vlog -sv +incdir+uvm_env uvm_env/elv_if.sv
vlog -sv +cover=bcesft   rtl/elv_fsm.sv rtl/elv_controller.sv
vlog -sv +incdir+uvm_env uvm_env/elv_pkg.sv uvm_env/elv_tb_top.sv

set summary [open logs/summary.txt w]
puts $summary [format "%-26s %-8s %-10s %-10s %-10s %s" TEST SEED UVM_ERROR UVM_FATAL REF_MODEL RESULT]

# ---------------- helper : read "UVM_ERROR :  n" from a log ----------------
proc uvm_count {logfile kind} {
    set n "?"
    if {[file exists $logfile]} {
        set fh  [open $logfile r]
        set txt [read $fh]
        close $fh
        if {[regexp "$kind :\\s+(\\d+)" $txt -> num]} { set n $num }
    }
    return $n
}

# ---------------- run one test ----------------
proc run_test_seed {test seed} {
    global PYTHON PY_MODEL summary
    set name ${test}_${seed}

    quit -sim                                       ;# close the previous test (if any)
    file delete -force stim_log.txt rtl_stops.txt   ;# a crashed test must not reuse old files

    # +acc keeps the internal signals visible for the waves
    vsim -voptargs=+acc -coverage -onfinish stop -sv_seed $seed -l logs/$name.log \
         work.tb_top +UVM_TESTNAME=$test
    run -all
    coverage save logs/$name.ucdb

    # Python reference model
    if {[catch {exec $PYTHON $PY_MODEL stim_log.txt rtl_stops.txt} out]} {
        set model FAIL
    } else {
        set model PASS
    }
    echo $out

    # UVM errors / fatals of this run (assertions + scoreboard)
    set errors [uvm_count logs/$name.log UVM_ERROR]
    set fatals [uvm_count logs/$name.log UVM_FATAL]

    if {$errors eq "0" && $fatals eq "0" && $model eq "PASS"} { set result PASS } else { set result FAIL }
    puts $summary [format "%-26s %-8s %-10s %-10s %-10s %s" $test "seed $seed" $errors $fatals $model $result]
}

# ---------------- run all ----------------
foreach t $TESTS { run_test_seed $t $SEED }
close $summary

# ---------------- coverage of all runs ----------------
eval vcover merge logs/merged.ucdb [glob logs/elv_*.ucdb]
vcover report -details -output logs/coverage_report.txt logs/merged.ucdb

echo "done : see logs/summary.txt , logs/coverage_report.txt and logs/<test>_<seed>.log"

# ---------------- exit in batch mode ----------------
# with vsim -c (make regress) QuestaSim must quit, or make waits forever;
# in the GUI it stays open
if {[batch_mode]} { quit -f }
