`ifndef ELV_SEQUENCER_SV
`define ELV_SEQUENCER_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

class elv_sequencer extends uvm_sequencer #(elv_sequence_item);

    `uvm_component_utils(elv_sequencer)                             // registration in the UVM factory

    function new(string name = "elv_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

endclass : elv_sequencer

`endif // ELV_SEQUENCER_SV