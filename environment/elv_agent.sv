`ifndef ELV_AGENT_SV
`define ELV_AGENT_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

class elv_agent extends uvm_agent;

    `uvm_component_utils(elv_agent)                                 // factory registration

    elv_driver    drvh;                                             // driver handle
    elv_monitor   monh;                                             // monitor handle
    elv_sequencer sqrh;                                             // sequencer handle
    virtual elv_if vif;                                             // virtual interface handle

    function new(string name = "elv_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // get the virtual interface from the top through the config db
        if (!uvm_config_db#(virtual elv_if)::get(this, "", "vif", vif))
            `uvm_fatal("NO_VIF", "virtual interface not received")

        monh = elv_monitor::type_id::create("monh", this);          // monitor always created

        if (get_is_active() == UVM_ACTIVE) begin                   // driver + sequencer only if active
            drvh = elv_driver   ::type_id::create("drvh", this);
            sqrh = elv_sequencer::type_id::create("sqrh", this);
        end
    endfunction : build_phase

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);

        monh.vif = vif;                                            // pass vif to the monitor

        if (get_is_active() == UVM_ACTIVE) begin
            drvh.seq_item_port.connect(sqrh.seq_item_export);      // driver <-> sequencer TLM connection
            drvh.vif = vif;                                        // pass vif to the driver
        end
    endfunction : connect_phase

endclass : elv_agent

`endif // ELV_AGENT_SV