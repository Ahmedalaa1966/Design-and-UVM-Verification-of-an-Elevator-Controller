`ifndef ELV_COVERAGE_SV
`define ELV_COVERAGE_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

class elv_coverage extends uvm_component;

    `uvm_component_utils(elv_coverage)

    uvm_analysis_export   #(elv_sequence_item) analysis_export;
    uvm_tlm_analysis_fifo #(elv_sequence_item) fifo;
    elv_sequence_item trn;

    covergroup elv_cg;
        // which kinds of events happened
        cp_kind  : coverpoint trn.kind {
                       bins hall_up      = {HALL_UP};
                       bins hall_down    = {HALL_DOWN};
                       bins car_req      = {CAR_REQ};
                       bins car_stop     = {CAR_STOP};
                       ignore_bins other = {CAR_LEAVE, WAIT, RESET, DOOR_HOLD, DOOR_GLITCH, DOOR_FORCE, DOOR_ON, DOOR_OFF};
                   }
        // every floor
        cp_floor : coverpoint trn.floor {
                       bins f[] = {[0:5]};
                   }
        // both cars
        cp_car   : coverpoint trn.car;

        // every button / stop on every floor (impossible buttons ignored)
        kind_x_floor : cross cp_kind, cp_floor {
                       ignore_bins no_up_top   = binsof(cp_kind) intersect {HALL_UP}   && binsof(cp_floor) intersect {5};
                       ignore_bins no_down_bsm = binsof(cp_kind) intersect {HALL_DOWN} && binsof(cp_floor) intersect {0};
                   }

        // each car stops at every floor (T7.4)
        stop_x_car_floor : cross cp_car, cp_floor iff (trn.kind == CAR_STOP);
    endgroup : elv_cg

    function new(string name = "elv_coverage", uvm_component parent = null);
        super.new(name, parent);
        elv_cg = new();
    endfunction : new

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        analysis_export = new("analysis_export", this);
        fifo            = new("fifo", this);
    endfunction : build_phase

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        analysis_export.connect(fifo.analysis_export);
    endfunction : connect_phase

    virtual task run_phase(uvm_phase phase);
        forever begin
            fifo.get(trn);
            elv_cg.sample();
        end
    endtask : run_phase

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info(get_type_name(), $sformatf("functional coverage = %0.2f %%", elv_cg.get_coverage()), UVM_LOW)
    endfunction : report_phase

endclass : elv_coverage

`endif // ELV_COVERAGE_SV