`ifndef ELV_PKG_SV
`define ELV_PKG_SV

package elv_tb_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"
    `include "elv_seq_item.sv"
    `include "elv_sequence.sv"
    `include "elv_sequencer.sv"
    `include "elv_driver.sv"
    `include "elv_monitor.sv"
    `include "elv_coverage.sv"
    `include "elv_scoreboard.sv"
    `include "elv_agent.sv"
    `include "elv_env.sv"
    `include "elv_test.sv"

endpackage : elv_tb_pkg

`endif // ELV_PKG_SV