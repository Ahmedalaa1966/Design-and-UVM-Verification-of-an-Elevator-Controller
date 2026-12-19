`ifndef ELV_TB_TOP_SV
`define ELV_TB_TOP_SV

// No `timescale here: the do file compiles the RTL and the interface without one,
// and QuestaSim stops (vsim-3009) if only some modules have a timescale.
// All files then use the default time unit of 1 ns, so #5 = 5 ns (100 MHz clock).

module tb_top;

    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import elv_tb_pkg::*;

    localparam FLOORS_NUM     = 6;
    localparam LOC_W          = $clog2(FLOORS_NUM);
    // !! keep these in sync with the Python reference model (elv_ref_model.py) !!
    //    TRAVEL_TIME  <-> TRAVEL_CYCLES
    //    start floor  <-> START_FLOOR   (both cars start on Ground = 1)
    //    door must close before the DUT dwell time (COUNT_TIME = 10 <-> DWELL_CYCLES)
    localparam TRAVEL_TIME    = 20;     // clock cycles to move one floor
    localparam DOOR_OPEN_TIME = 5;      // clock cycles the door stays open at a stop (< 10)

    // ---------------------------------------------------
    // Clock
    // ---------------------------------------------------
    logic clk = 1'b0;
    always #5 clk = ~clk;                 // 10 ns period

    // ---------------------------------------------------
    // Interface
    // ---------------------------------------------------
    elv_if elv_vif (clk);

    // ---------------------------------------------------
    // DUT
    // ---------------------------------------------------
    elevator_controller #(.FLOORS_NUM(FLOORS_NUM)) dut (
        .bus (elv_vif)                    // whole interface connected through the dut modport
    );

    // ---------------------------------------------------
    // Reset (active low)
    // ---------------------------------------------------
    initial begin
        elv_vif.rst_n = 1'b0;
        repeat (3) @(posedge clk);
        @(negedge clk);                   // release away from the clock edge (no race)
        elv_vif.rst_n = 1'b1;
    end

    // ---------------------------------------------------
    // Building model (not part of the DUT)
    //  - moves each car one floor every TRAVEL_TIME cycles while up/down = 1
    //  - opens the door when the car stops, closes it after DOOR_OPEN_TIME
    //  - both cars start on the Ground floor (index 1)
    // ---------------------------------------------------
    logic [LOC_W-1:0] loc        [2];
    int               travel_cnt [2];
    int               door_cnt   [2];
    logic [1:0]       stop_d;
    logic [1:0]       door_auto;          // door opened by the building at a stop

    assign elv_vif.elevators_location = {loc[1], loc[0]};
    assign elv_vif.doors_status       = door_auto | elv_vif.door_force;   // + passenger blocking / faulty sensor

    initial begin
        loc[0] = 1;  loc[1] = 1;
        travel_cnt[0] = 0;  travel_cnt[1] = 0;
        door_cnt[0]   = 0;  door_cnt[1]   = 0;
        stop_d               = '0;
        door_auto            = '0;
        elv_vif.door_force   = '0;        // nothing forced until a sequence asks for it
    end

    always @(posedge clk) begin
        for (int e = 0; e < 2; e++) begin
            // ---- motion ----
            if (elv_vif.up[e] || elv_vif.down[e]) begin
                if (travel_cnt[e] == TRAVEL_TIME-1) begin
                    travel_cnt[e] <= 0;
                    if (elv_vif.up[e]) loc[e] <= loc[e] + 1;
                    else               loc[e] <= loc[e] - 1;
                end else begin
                    travel_cnt[e] <= travel_cnt[e] + 1;
                end
            end else begin
                travel_cnt[e] <= 0;
            end

            // ---- door ----
            if (elv_vif.stop[e] && !stop_d[e]) begin          // car just stopped -> open
                door_auto[e]            <= 1'b1;
                door_cnt[e]             <= DOOR_OPEN_TIME;
            end else if (door_cnt[e] > 0) begin
                door_cnt[e] <= door_cnt[e] - 1;
                if (door_cnt[e] == 1) door_auto[e] <= 1'b0;              // close
            end
        end
        stop_d <= elv_vif.stop;
    end

    // ---------------------------------------------------
    // UVM start
    // ---------------------------------------------------
    initial begin
        uvm_config_db#(virtual elv_if)::set(null, "*", "vif", elv_vif);
        run_test("elv_test");            // +UVM_TESTNAME on the command line overrides this
    end

endmodule : tb_top

`endif // ELV_TB_TOP_SV