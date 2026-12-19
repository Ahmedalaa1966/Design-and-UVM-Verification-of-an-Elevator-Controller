`ifndef ELV_ENV_SV
`define ELV_ENV_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

class elv_env extends uvm_env;

    `uvm_component_utils(elv_env)

    elv_agent      agenth;
    elv_scoreboard scbh;
    elv_coverage   covh;

    function new(string name = "elv_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agenth = elv_agent     ::type_id::create("agenth", this);   // agent
        scbh   = elv_scoreboard::type_id::create("scbh",   this);   // scoreboard
        covh   = elv_coverage  ::type_id::create("covh",   this);   // coverage collector
        `uvm_info(get_type_name(), "elv Environment build phase", UVM_LOW)
    endfunction : build_phase

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        agenth.monh.mon_ap.connect(scbh.analysis_export);          // monitor -> scoreboard
        agenth.monh.mon_ap.connect(covh.analysis_export);          // monitor -> coverage
    endfunction : connect_phase

endclass : elv_env

`endif // ELV_ENV_SV