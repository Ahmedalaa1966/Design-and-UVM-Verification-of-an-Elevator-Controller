`ifndef ELV_DRIVER_SV
`define ELV_DRIVER_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

class elv_driver extends uvm_driver #(elv_sequence_item);

    `uvm_component_utils(elv_driver)

    virtual elv_if vif;      // assigned by the agent in connect_phase

    localparam FLOORS_NUM   = 6;
    localparam RESET_CYCLES = 3;                           // clock edges a mid-test reset is held low

    function new(string name = "elv_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    virtual function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        if (vif == null)
            `uvm_fatal("NO_VIF", "virtual interface not assigned to driver")
    endfunction : end_of_elaboration_phase

    virtual task run_phase(uvm_phase phase);
        elv_sequence_item trn;

        // no button pressed at the start
        vif.up_call          <= '0;
        vif.down_call        <= '0;
        vif.requested_floors <= '0;
        vif.door_force       <= '0;

        wait (vif.rst_n === 1'b1);                         // wait for reset release

        forever begin
            seq_item_port.get_next_item(trn);
            drive_item(trn);
            seq_item_port.item_done();
        end
    endtask : run_phase

    // press one button for one clock cycle, then wait trn.delay cycles.
    // Timing: the action is seen on one clock edge, the next item's action delay+1 edges later
    // (at least 2 edges apart, because the button is released on the next falling edge).
    // DOOR_HOLD / DOOR_GLITCH : the door of trn.car is forced for trn.length cycles, then trn.delay
    //         cycles are waited (the next item's action comes length+delay edges later).
    // RESET : rst_n is held low for RESET_CYCLES rising edges, then trn.delay cycles are waited
    //         (the next item's action comes delay+3 edges later).
    virtual task drive_item(elv_sequence_item trn);

        // asynchronous reset in the middle of the test
        if (trn.kind == RESET) begin
            @(negedge vif.clk);
            vif.rst_n = 1'b0;                              // assert away from the clock edge
            repeat (RESET_CYCLES) @(negedge vif.clk);      // held for RESET_CYCLES rising edges
            vif.rst_n = 1'b1;                              // release on a falling edge (no race)
            `uvm_info(get_type_name(), $sformatf("drove %s", trn.convert2string()), UVM_HIGH)
            repeat (trn.delay) @(posedge vif.clk);
            return;
        end

        // door forced open / released and left like that (the sequence goes on meanwhile)
        if (trn.kind == DOOR_FORCE) begin
            @(negedge vif.clk);
            vif.door_force[trn.car] = (trn.length != 0);
            @(negedge vif.clk);                            // same timing as a button press
            `uvm_info(get_type_name(), $sformatf("drove %s level=%0d", trn.convert2string(), trn.length), UVM_HIGH)
            repeat (trn.delay) @(posedge vif.clk);
            return;
        end

        // door kept open by a passenger (HOLD) or a faulty door sensor toggling 1/0 (GLITCH)
        if (trn.kind == DOOR_HOLD || trn.kind == DOOR_GLITCH) begin
            for (int i = 0; i < trn.length; i++) begin
                @(negedge vif.clk);
                vif.door_force[trn.car] = (trn.kind == DOOR_HOLD) ? 1'b1 : ~i[0];   // GLITCH : 1,0,1,0 ...
            end
            @(negedge vif.clk);
            vif.door_force[trn.car] = 1'b0;                // door / sensor back to normal
            `uvm_info(get_type_name(), $sformatf("drove %s length=%0d", trn.convert2string(), trn.length), UVM_HIGH)
            repeat (trn.delay) @(posedge vif.clk);
            return;
        end

        @(negedge vif.clk);
        case (trn.kind)
            HALL_UP      : vif.up_call[trn.floor]                              = 1'b1;
            HALL_DOWN    : vif.down_call[trn.floor]                            = 1'b1;
            CAR_REQ      : vif.requested_floors[trn.car*FLOORS_NUM + trn.floor] = 1'b1;
            default      : ;                                                             // WAIT : nothing
        endcase

        @(negedge vif.clk);                                // release the button
        vif.up_call          = '0;
        vif.down_call        = '0;
        vif.requested_floors = '0;

        `uvm_info(get_type_name(), $sformatf("drove %s", trn.convert2string()), UVM_HIGH)

        repeat (trn.delay) @(posedge vif.clk);
    endtask : drive_item

endclass : elv_driver

`endif // ELV_DRIVER_SV