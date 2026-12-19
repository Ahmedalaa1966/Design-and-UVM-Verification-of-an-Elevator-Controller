`ifndef ELV_MONITOR_SV
`define ELV_MONITOR_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

class elv_monitor extends uvm_monitor;

    `uvm_component_utils(elv_monitor)

    virtual elv_if vif;                                      // assigned by the agent in connect_phase
    uvm_analysis_port #(elv_sequence_item) mon_ap;           // broadcasts observed transactions

    localparam FLOORS_NUM = 6;
    localparam LOC_W      = $clog2(FLOORS_NUM);

    int cycle;                                               // clock counter since reset release

    function new(string name = "elv_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon_ap = new("mon_ap", this);
    endfunction : build_phase

    virtual function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        if (vif == null)
            `uvm_fatal("NO_VIF", "virtual interface not assigned to monitor")
    endfunction : end_of_elaboration_phase

    virtual task run_phase(uvm_phase phase);
        logic [1:0] stop_d;                                  // stop of the previous clock
        logic [1:0] force_d;                                 // forced door of the previous clock

        wait (vif.rst_n === 1'b1);
        stop_d  = '0;
        force_d = '0;
        cycle  = 0;                                          // first clock after reset = cycle 0
                                                             // (same counting as the Python reference model)

        forever begin
            @(posedge vif.clk);

            // 0) reset held low on this clock (mid-test reset) : the cycle counter keeps running
            if (!vif.rst_n) send(RESET, 0, 0);

            // 1) car events : stop starts / stop ends
            for (int e = 0; e < 2; e++) begin
                if ( vif.stop[e] && !stop_d[e]) send(CAR_STOP,  e, get_loc(e));
                if (!vif.stop[e] &&  stop_d[e]) send(CAR_LEAVE, e, get_loc(e));
            end
            stop_d = vif.stop;

            // 1b) door forced open / released by the testbench (passenger or faulty sensor)
            for (int e = 0; e < 2; e++)
                if (vif.door_force[e] !== force_d[e]) send(vif.door_force[e] ? DOOR_ON : DOOR_OFF, e, 0);
            force_d = vif.door_force;

            // 2) button presses
            for (int f = 0; f < FLOORS_NUM; f++) begin
                if (vif.up_call[f])   send(HALL_UP,   0, f);
                if (vif.down_call[f]) send(HALL_DOWN, 0, f);
                for (int e = 0; e < 2; e++)
                    if (vif.requested_floors[e*FLOORS_NUM + f]) send(CAR_REQ, e, f);
            end

            cycle++;                                         // next clock
        end
    endtask : run_phase

    // floor of car e
    function int get_loc(int e);
        return vif.elevators_location[e*LOC_W +: LOC_W];
    endfunction : get_loc

    // build a transaction and broadcast it
    function void send(elv_kind_e kind, int car, int floor);
        elv_sequence_item trn;
        trn       = elv_sequence_item::type_id::create("trn");
        trn.kind  = kind;
        trn.car   = car;
        trn.floor = floor;
        trn.delay = 0;
        trn.cycle = cycle;
        `uvm_info(get_type_name(), $sformatf("observed %s", trn.convert2string()), UVM_MEDIUM)
        mon_ap.write(trn);
    endfunction : send

endclass : elv_monitor

`endif // ELV_MONITOR_SV