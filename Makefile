#=============================================================================
# Makefile - two-elevator controller (QuestaSim, Windows terminal)
#
#   make regress                 all tests in TESTS, batch mode (no GUI)
#   make regress SEED=3          same, with another seed
#   make regress-gui             all tests, QuestaSim GUI stays open
#   make test TEST=elv_dispatcher_test SEED=2
#                                one test, batch mode
#   make gui  TEST=elv_corner_test
#                                one test in the GUI, with waveforms
#   make cov                     open the merged coverage in the coverage viewer
#   make clean                   delete work/, logs/ and all generated files
#   make fresh                   clean, then regress
#
# Needs: GNU make, and QuestaSim's vsim on the PATH.
# Everything is done through vsim / Tcl, so it works from PowerShell, cmd
# or Git Bash alike.
#=============================================================================

TEST ?= elv_corner_test
SEED ?= 1
VSIM ?= vsim

.PHONY: help regress regress-gui test gui cov clean fresh

help:
	@echo "make regress  [SEED=n]            all tests, batch mode"
	@echo "make regress-gui [SEED=n]         all tests, GUI"
	@echo "make test TEST=<name> [SEED=n]    one test, batch mode"
	@echo "make gui  TEST=<name> [SEED=n]    one test, GUI + waves"
	@echo "make cov                          open merged coverage"
	@echo "make clean / make fresh"

regress:
	$(VSIM) -c -do "set SEED $(SEED); do regress.do"

regress-gui:
	$(VSIM) -do "set SEED $(SEED); do regress.do"

test:
	$(VSIM) -c -do "set TEST $(TEST); set SEED $(SEED); do run_uvm.do"

gui:
	$(VSIM) -do "set TEST $(TEST); set SEED $(SEED); do run_uvm.do"

cov:
	$(VSIM) -viewcov logs/merged.ucdb

clean:
	$(VSIM) -c -do "file delete -force work logs transcript vsim.wlf stim_log.txt rtl_stops.txt uvm_cov.ucdb uvm_cov_report.txt uvm_run_log.txt; quit -f"

fresh: clean regress