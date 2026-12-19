`ifndef ELV_SEQ_ITEM_SV
`define ELV_SEQ_ITEM_SV

`include "uvm_macros.svh"
import uvm_pkg::*;

// kind of transaction
//  - HALL_UP / HALL_DOWN / CAR_REQ : button presses (driven by the sequences)
//  - CAR_STOP / CAR_LEAVE          : events seen by the monitor only
//  - WAIT                          : press nothing, only wait <delay> cycles (driven only)
//  - RESET                         : asynchronous reset in the middle of a test
//                                    (driven by the sequences + seen by the monitor)
//  - DOOR_HOLD                     : door of <car> kept open for <length> cycles (passenger in the door)
//  - DOOR_GLITCH                   : door sensor of <car> toggles 1/0 for <length> cycles (faulty sensor)
//  - DOOR_FORCE                    : door of <car> forced open (length=1) / released (length=0) until changed
//  - DOOR_ON / DOOR_OFF            : events seen by the monitor only (forced door opened / released),
//                                    logged for the Python reference model
typedef enum {HALL_UP, HALL_DOWN, CAR_REQ, CAR_STOP, CAR_LEAVE, WAIT, RESET,
              DOOR_HOLD, DOOR_GLITCH, DOOR_FORCE, DOOR_ON, DOOR_OFF} elv_kind_e;

class elv_sequence_item extends uvm_sequence_item;

    `uvm_object_utils(elv_sequence_item)                    // registration to the UVM factory

    localparam FLOORS_NUM = 6;

    // fields
    rand elv_kind_e     kind;                               // what happened
    rand bit            car;                                // car number (CAR_REQ / CAR_STOP / CAR_LEAVE)
    rand bit [2:0]      floor;                              // floor index 0 = Basement ... 5 = Floor 4
    rand int unsigned   delay;                              // clock cycles to wait after the press
    int unsigned        length;                             // DOOR_HOLD / DOOR_GLITCH : cycles the door is forced
    int                 cycle;                              // clock cycle of the event (filled by the monitor,
                                                            // counted from the first clock after reset)

    // constraints
    constraint c_kind  { kind inside {HALL_UP, HALL_DOWN, CAR_REQ}; }       // random items only press buttons
    constraint c_floor { floor < FLOORS_NUM;
                         (kind == HALL_UP)   -> (floor != FLOORS_NUM-1);    // no UP button on top floor
                         (kind == HALL_DOWN) -> (floor != 0);               // no DOWN button in basement
                       }
    constraint c_delay { delay inside {[20:300]}; }

    function new(string name = "elv_sequence_item");
        super.new(name);
    endfunction : new

    virtual function string convert2string();
        return $sformatf("cycle=%0d kind=%-9s car=%0d floor=%0d delay=%0d", cycle, kind.name(), car, floor, delay);
    endfunction : convert2string

endclass : elv_sequence_item

`endif // ELV_SEQ_ITEM_SV