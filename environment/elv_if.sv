`ifndef ELV_IF_SV
`define ELV_IF_SV

interface elv_if (input logic clk);

    import uvm_pkg::*;                                 // so assertion failures count as UVM errors
    `include "uvm_macros.svh"

    localparam FLOORS_NUM = 6;
    localparam LOC_W      = $clog2(FLOORS_NUM);

    // ---------------------------------------------------
    // signals (same names as the DUT ports)
    // ---------------------------------------------------
    logic                        rst_n;                // active low reset
    logic [FLOORS_NUM-1:0]       up_call;              // hall UP buttons      (driver)
    logic [FLOORS_NUM-1:0]       down_call;            // hall DOWN buttons    (driver)
    logic [(2*FLOORS_NUM)-1:0]   requested_floors;     // buttons inside cars  (driver)
    logic [(2*LOC_W)-1:0]        elevators_location;   // car positions        (building model)
    logic [1:0]                  doors_status;         // 1 = door open        (building model)
    logic [1:0]                  up;                   // DUT outputs
    logic [1:0]                  down;
    logic [1:0]                  stop;
    logic [1:0]                  door_force;           // testbench only : door kept open by a passenger /
                                                       // faulty door sensor (OR-ed with the building door)

    // DUT view: it reads the inputs and drives the result
    modport dut (
        input  clk, rst_n, up_call, down_call, requested_floors,
               elevators_location, doors_status,
        output up, down, stop
    );

    // driver view: presses the buttons, forces the door
    modport drv (
        input  clk, rst_n,
        output up_call, down_call, requested_floors, door_force
    );

    // monitor view: only watches
    modport mon (
        input  clk, rst_n, up_call, down_call, requested_floors,
               elevators_location, doors_status, up, down, stop
    );

    // ---------------------------------------------------
    // assertions (safety rules from the spec + test plan)
    // ---------------------------------------------------
    // SVA1 : a car never moves while its door is open
    a_door_0 : assert property (@(posedge clk) disable iff (!rst_n) doors_status[0] |-> !(up[0] || down[0]))
               else `uvm_error("SVA1", "car 0 moving with door open")
    a_door_1 : assert property (@(posedge clk) disable iff (!rst_n) doors_status[1] |-> !(up[1] || down[1]))
               else `uvm_error("SVA1", "car 1 moving with door open")

    // SVA2 : up and down are never active together
    a_dir_0  : assert property (@(posedge clk) disable iff (!rst_n) !(up[0] && down[0]))
               else `uvm_error("SVA2", "car 0 up and down at the same time")
    a_dir_1  : assert property (@(posedge clk) disable iff (!rst_n) !(up[1] && down[1]))
               else `uvm_error("SVA2", "car 1 up and down at the same time")

    // SVA3 : stop is never active together with up or down
    a_stop_0 : assert property (@(posedge clk) disable iff (!rst_n) stop[0] |-> !(up[0] || down[0]))
               else `uvm_error("SVA3", "car 0 stop together with up/down")
    a_stop_1 : assert property (@(posedge clk) disable iff (!rst_n) stop[1] |-> !(up[1] || down[1]))
               else `uvm_error("SVA3", "car 1 stop together with up/down")

    // SVA4 : the location moves one floor at a time (checks the building model / sensor)
    a_loc_0  : assert property (@(posedge clk) disable iff (!rst_n)
                   (elevators_location[2:0] != $past(elevators_location[2:0])) |->
                   ((elevators_location[2:0] == $past(elevators_location[2:0]) + 3'd1) ||
                    (elevators_location[2:0] == $past(elevators_location[2:0]) - 3'd1)))
               else `uvm_error("SVA4", "car 0 location jumped more than one floor")
    a_loc_1  : assert property (@(posedge clk) disable iff (!rst_n)
                   (elevators_location[5:3] != $past(elevators_location[5:3])) |->
                   ((elevators_location[5:3] == $past(elevators_location[5:3]) + 3'd1) ||
                    (elevators_location[5:3] == $past(elevators_location[5:3]) - 3'd1)))
               else `uvm_error("SVA4", "car 1 location jumped more than one floor")

    // SVA5 (T5.4) : a parked car with its door open stays parked on the next clock
    a_hold_0 : assert property (@(posedge clk) disable iff (!rst_n) (stop[0] && doors_status[0]) |=> stop[0])
               else `uvm_error("SVA5", "car 0 left the floor with its door open")
    a_hold_1 : assert property (@(posedge clk) disable iff (!rst_n) (stop[1] && doors_status[1]) |=> stop[1])
               else `uvm_error("SVA5", "car 1 left the floor with its door open")

    // SVA6 (T1.1) : during reset every output is 0
    a_reset  : assert property (@(posedge clk) !rst_n |-> (up == 2'b00 && down == 2'b00 && stop == 2'b00))
               else `uvm_error("SVA6", "outputs not 0 during reset")

endinterface : elv_if

`endif // ELV_IF_SV