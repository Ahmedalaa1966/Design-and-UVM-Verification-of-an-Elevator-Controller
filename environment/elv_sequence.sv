`ifndef ELV_SEQUENCE_SV
`define ELV_SEQUENCE_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

//-----------------------------------------------------------------------------
// elv_sequence : basic random sequence (10 random presses), used by elv_test
//-----------------------------------------------------------------------------
class elv_sequence extends uvm_sequence #(elv_sequence_item);

    `uvm_object_utils(elv_sequence)                                 // registration in the UVM factory

    function new(string name = "elv_sequence");                     // constructor
        super.new(name);
    endfunction : new

    virtual task body();
        elv_sequence_item trn;                                      // handle for the sequence item
        `uvm_info(get_type_name(), "starting the uvm sequence", UVM_LOW)

        repeat (10) begin
            trn = elv_sequence_item::type_id::create("trn");        // create the transaction
            start_item(trn);                                       // blocks until the sequencer grants access
            if (!trn.randomize())                                  // randomize the transaction's fields
                `uvm_error(get_type_name(), "randomization failed")
            finish_item(trn);                                      // blocks until the driver finishes the item
            `uvm_info(get_type_name(),
                      $sformatf("generated transaction %s", trn.convert2string()),
                      UVM_LOW)
        end
    endtask : body

endclass : elv_sequence

//=============================================================================
// Directed sequences for the test plan (one sequence per feature, T1 .. T7)
//
// Every step is "do this, then wait N clock cycles before the next step".
// Both cars start on the Ground floor (1). Travel = 20 cycles / floor,
// door dwell = 10 cycles. The cycle in each comment is when the step
// happens (counted from the first clock after reset, like the monitor).
// Each scenario was checked RTL vs Python reference model before it was
// written here; every run is checked again by the scoreboard + the model.
//=============================================================================

//-----------------------------------------------------------------------------
// base sequence : small helpers so the scenarios read like the test plan
//-----------------------------------------------------------------------------
class elv_base_seq extends uvm_sequence #(elv_sequence_item);

    `uvm_object_utils(elv_base_seq)

    function new(string name = "elv_base_seq");
        super.new(name);
    endfunction : new

    // send one item (no randomization : fixed values)
    protected task send(elv_kind_e kind, int car, int floor, int unsigned wait_after, int unsigned length = 0);
        elv_sequence_item trn;
        trn = elv_sequence_item::type_id::create("trn");
        start_item(trn);
        trn.kind  = kind;
        trn.car   = car;
        trn.floor = floor;
        trn.delay = wait_after;
        trn.length = length;
        finish_item(trn);
    endtask : send

    task hall_up     (int floor,      int unsigned wait_after); send(HALL_UP,      0,   floor, wait_after); endtask
    task hall_down   (int floor,      int unsigned wait_after); send(HALL_DOWN,    0,   floor, wait_after); endtask
    task car_req     (int car, int floor, int unsigned wait_after); send(CAR_REQ,  car, floor, wait_after); endtask
    task wait_cycles (int unsigned n);                          send(WAIT,         0,   0,     n);          endtask
    task door_hold   (int car, int unsigned cycles, int unsigned wait_after); send(DOOR_HOLD,   car, 0, wait_after, cycles); endtask  // passenger keeps the door open
    task door_glitch (int car, int unsigned cycles, int unsigned wait_after); send(DOOR_GLITCH, car, 0, wait_after, cycles); endtask  // faulty sensor 1/0/1/0
    task door_open   (int car, int unsigned wait_after); send(DOOR_FORCE, car, 0, wait_after, 1); endtask  // force the door open (stays open)
    task door_close  (int car, int unsigned wait_after); send(DOOR_FORCE, car, 0, wait_after, 0); endtask  // release the forced door
    task reset_dut   (int unsigned wait_after);                 send(RESET,        0,   0,     wait_after); endtask  // next step comes wait_after+3 cycles later

    // print which test-plan rows this sequence covers
    protected function void banner(string rows);
        `uvm_info(get_type_name(), {"==== running ", rows, " ===="}, UVM_LOW)
    endfunction : banner

endclass : elv_base_seq

//-----------------------------------------------------------------------------
// T1.1-T1.2 reset and idle
//-----------------------------------------------------------------------------
class elv_reset_seq extends elv_base_seq;

    `uvm_object_utils(elv_reset_seq)

    function new(string name = "elv_reset_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("T1.1-T1.2 reset and idle");
        wait_cycles(500);                                        // T1.1 reset is checked by assertion SVA6,
                                                                 // T1.2 nothing may move (no stop expected)
    endtask : body

endclass : elv_reset_seq

//-----------------------------------------------------------------------------
// T2.1-T2.4 first response
//-----------------------------------------------------------------------------
class elv_first_response_seq extends elv_base_seq;

    `uvm_object_utils(elv_first_response_seq)

    function new(string name = "elv_first_response_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("T2.1-T2.4 first response");
        hall_up(4, 148);                  // cycle    1 : T2.1 call above idle cars (tie -> car 0)
        hall_up(0, 149);                  // cycle  150 : T2.2 call below : car 1 (idle at 1) is nearer than car 0 (at 4)
        hall_up(0, 99);                   // cycle  300 : T2.3 call on car 1's own floor -> door opens, no move
        car_req(1, 5, 199);               // cycle  400 : T2.4 passenger in car 1 goes up
        car_req(0, 2, 1);                 // cycle  600 : T2.4 passenger in car 0 goes down
    endtask : body

endclass : elv_first_response_seq

//-----------------------------------------------------------------------------
// T3.1-T3.5 stopping on the way
//-----------------------------------------------------------------------------
class elv_on_the_way_seq extends elv_base_seq;

    `uvm_object_utils(elv_on_the_way_seq)

    function new(string name = "elv_on_the_way_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("T3.1-T3.5 stopping on the way");
        car_req(1, 0, 1);                 // cycle    1 : car 1 busy going down
        car_req(0, 5, 1);                 // cycle    3 : car 0 busy going up
        hall_up(3, 1);                    // cycle    5 : T3.1 car 0 stops at 3 on its way up
        hall_down(4, 32);                 // cycle    7 : T3.2 car 0 passes 4 going up, serves it after 5
        car_req(1, 5, 159);               // cycle   40 : car 1 goes up to 5 (out of the way for part 2)
        car_req(0, 0, 1);                 // cycle  200 : car 0 goes down from 4
        car_req(1, 0, 1);                 // cycle  202 : car 1 goes down from 5 (busy, behind car 0)
        hall_down(2, 1);                  // cycle  204 : T3.3 car 0 stops at 2 on its way down
        hall_up(3, 243);                  // cycle  206 : T3.4 car 0 passes 3 going down, serves it later
        hall_down(4, 1);                  // cycle  450 : T3.5 car 0 (idle at 3) goes up, 4 is the last call -> turns around
    endtask : body

endclass : elv_on_the_way_seq

//-----------------------------------------------------------------------------
// T4.1-T4.2 car request priority
//-----------------------------------------------------------------------------
class elv_priority_seq extends elv_base_seq;

    `uvm_object_utils(elv_priority_seq)

    function new(string name = "elv_priority_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("T4.1-T4.2 car request priority");
        car_req(0, 3, 39);                // cycle    1 : car 0 up to 3
        car_req(1, 0, 4);                 // cycle   41 : car 1 busy going down (away from the next call)
        car_req(0, 0, 1);                 // cycle   46 : T4.1 car request behind ...
        hall_down(5, 247);                // cycle   48 : ... and hall call ahead -> car request first (0), then 5
        car_req(0, 2, 61);                // cycle  296 : car 0 down to 2
        car_req(1, 5, 2);                 // cycle  358 : car 1 busy leaving 0 going up (away from the next calls)
        hall_down(4, 1);                  // cycle  361 : T4.2 (car 0 parked at 2, going down) hall call behind, pressed first
        hall_down(1, 1);                  // cycle  363 : T4.2 hall call ahead -> served first (1), then 4
    endtask : body

endclass : elv_priority_seq

//-----------------------------------------------------------------------------
// T6.1-T6.5 dispatcher (two cars)
//-----------------------------------------------------------------------------
class elv_dispatcher_seq extends elv_base_seq;

    `uvm_object_utils(elv_dispatcher_seq)

    function new(string name = "elv_dispatcher_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("T6.1-T6.5 dispatcher (two cars)");
        hall_up(3, 3);                    // cycle    1 : T6.1 both idle, equal distance -> car 0
        hall_down(4, 114);                // cycle    5 : T6.2 car 0 busy (going away) -> idle car 1
        car_req(1, 0, 129);               // cycle  120 : car 1 down to 0
        car_req(0, 5, 1);                 // cycle  250 : car 0 up from 3
        hall_up(4, 147);                  // cycle  252 : T6.2 busy car 0 closer + heading to it beats idle car 1
        car_req(0, 0, 1);                 // cycle  400 : car 0 down from 5
        car_req(1, 5, 48);                // cycle  401 : car 1 up from 0
        hall_down(4, 9);                  // cycle  450 : T6.3 both busy, both going away -> closer car
        hall_down(4, 239);                // cycle  460 : T6.4 same call again while pending -> ignored
        hall_up(0, 1);                    // cycle  700 : T6.5 many calls at once
        hall_up(1, 1);                    // cycle  701 : 
        hall_down(2, 1);                  // cycle  702 : 
        hall_up(2, 1);                    // cycle  703 : 
        hall_down(3, 1);                  // cycle  704 : 
        hall_down(5, 1);                  // cycle  705 : 
        hall_up(4, 1);                    // cycle  706 : 
    endtask : body

endclass : elv_dispatcher_seq

//-----------------------------------------------------------------------------
// T7.1-T7.4 request handling
//-----------------------------------------------------------------------------
class elv_request_seq extends elv_base_seq;

    `uvm_object_utils(elv_request_seq)

    function new(string name = "elv_request_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("T7.1-T7.4 request handling");
        car_req(0, 3, 44);                // cycle    1 : car 0 up to 3
        car_req(0, 3, 1);                 // cycle   46 : T7.1 own floor while door open -> ignored
        hall_up(3, 51);                   // cycle   48 : T7.2 same-direction call at the open car -> absorbed
        hall_up(5, 1);                    // cycle  100 : T7.3 invalid: no UP button on the top floor
        hall_down(0, 97);                 // cycle  102 : T7.3 invalid: no DOWN button in the basement
        car_req(0, 0, 1);                 // cycle  200 : T7.4 every floor, both cars, every valid hall button
        car_req(0, 1, 1);                 // cycle  202 : 
        car_req(0, 2, 1);                 // cycle  204 : 
        car_req(0, 3, 1);                 // cycle  206 : 
        car_req(0, 4, 1);                 // cycle  208 : 
        car_req(0, 5, 1);                 // cycle  210 : 
        car_req(1, 0, 1);                 // cycle  212 : 
        car_req(1, 1, 1);                 // cycle  214 : 
        car_req(1, 2, 1);                 // cycle  216 : 
        car_req(1, 3, 1);                 // cycle  218 : 
        car_req(1, 4, 1);                 // cycle  220 : 
        car_req(1, 5, 1);                 // cycle  222 : 
        hall_up(0, 1);                    // cycle  224 : 
        hall_up(1, 1);                    // cycle  226 : 
        hall_up(2, 1);                    // cycle  228 : 
        hall_up(3, 1);                    // cycle  230 : 
        hall_up(4, 1);                    // cycle  232 : 
        hall_down(1, 1);                  // cycle  234 : 
        hall_down(2, 1);                  // cycle  236 : 
        hall_down(3, 1);                  // cycle  238 : 
        hall_down(4, 1);                  // cycle  240 : 
        hall_down(5, 1);                  // cycle  242 : 
    endtask : body

endclass : elv_request_seq

//-----------------------------------------------------------------------------
// Coverage corner cases (both cars): branches the other tests never reach
//   - IDLE with a DOWN call on the car's own floor
//   - CHECK_DOWN_FLOORS -> STOP for an UP call on the car's floor (turn-around)
//   - CHECK_UP / CHECK_DOWN reopen : a call on the car's floor in the 1-cycle
//     CHECK window (timing-exact : do not change the delays)
//   - asynchronous reset in the middle of the run, while each car is moving
//     up, moving down and stopped (FSM reset arcs UP/DOWN/STOP -> IDLE, both cars)
//   - stop on the way and continue (STOP -> UP / DOWN) and reverse after a stop
//     (CHECK -> UP / DOWN), both cars
//   - door kept open after the dwell time (passenger in the door) and a faulty
//     door sensor that reads open in CHECK (door-open branches of STOP / CHECK), both cars
//   - one car owns 8 hall calls (pending counter bit 3) : the other car is frozen
//     on its way down by a door held open, so every call goes to the idle car
//-----------------------------------------------------------------------------
class elv_corner_seq extends elv_base_seq;

    `uvm_object_utils(elv_corner_seq)

    function new(string name = "elv_corner_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        banner("coverage corner cases");
        hall_down(1, 28);           // cycle    1 : car 0: down call on its own floor while idle            (IDLE dn_here)
        car_req(0, 0, 1);           // cycle   30 : car 0 goes down to the basement
        car_req(1, 5, 24);          // cycle   32 : car 1 busy going up, away from the basement
        hall_up(0, 142);            // cycle   57 : car 0: up call at its floor while parked going down    (CHECK_DOWN -> STOP)
        car_req(0, 3, 71);          // cycle  200 : car 0 goes up to floor 3
        hall_up(3, 77);             // cycle  272 : car 0: up call in the 1-cycle CHECK_UP window           (CHECK_UP reopen)
        car_req(0, 1, 51);          // cycle  350 : car 0 goes down to floor 1
        hall_down(1, 47);           // cycle  402 : car 0: down call in the 1-cycle CHECK_DOWN window       (CHECK_DOWN reopen)
        hall_down(5, 49);           // cycle  450 : car 1: down call on its own floor while idle            (IDLE dn_here)
        car_req(1, 2, 54);          // cycle  500 : car 1 goes down to floor 2
        car_req(0, 0, 10);          // cycle  555 : car 0 busy going down, away from floor 2
        hall_up(2, 83);             // cycle  566 : car 1: up call at its floor while parked going down    (CHECK_DOWN -> STOP)
        car_req(1, 4, 51);          // cycle  650 : car 1 goes up to floor 4
        hall_up(4, 47);             // cycle  702 : car 1: up call in the 1-cycle CHECK_UP window           (CHECK_UP reopen)
        car_req(1, 3, 31);          // cycle  750 : car 1 goes down to floor 3
        hall_down(3, 1);            // cycle  782 : car 1: down call in the 1-cycle CHECK_DOWN window       (CHECK_DOWN reopen)

        // ---- asynchronous reset in the middle of the run (FSM reset arcs) ----
        wait_cycles(60);            // cycle  784 : let both cars finish (car 0 idle at B, car 1 idle at F2)
        car_req(0, 4, 1);           // cycle  845 : car 0 moves up   B  -> F3
        car_req(1, 0, 11);          // cycle  847 : car 1 moves down F2 -> B
        reset_dut(22);              // cycle  859 : reset while car 0 UP and car 1 DOWN                   (UP -> IDLE, DOWN -> IDLE)
        car_req(0, 1, 1);           // cycle  884 : car 0 moves up   B  -> G   (requests lost by the reset)
        car_req(1, 2, 27);          // cycle  886 : car 1 moves down F2 -> F1
        reset_dut(47);              // cycle  914 : reset while both cars are stopped with the door open   (STOP -> IDLE)
        car_req(0, 2, 1);           // cycle  964 : after reset : car 0 goes G -> F1, normal service again
        hall_down(4, 1);            // cycle  966 : after reset : hall call served by car 1

        // ---- second mid-run reset : directions swapped (car 0 DOWN, car 1 UP) ----
        wait_cycles(60);            // cycle  968 : let both cars finish (car 0 idle at F1, car 1 idle at F3)
        car_req(1, 5, 1);           // cycle 1029 : car 1 moves up   F3 -> F4
        car_req(0, 0, 9);           // cycle 1031 : car 0 moves down F1 -> B
        reset_dut(30);              // cycle 1041 : reset while car 0 DOWN and car 1 UP                   (DOWN -> IDLE, UP -> IDLE)
        car_req(0, 1, 1);           // cycle 1074 : after reset : car 0 goes F1 -> G, normal service again

        // ---- stop on the way and keep going (STOP -> UP / DOWN without CHECK) ----
        wait_cycles(60);            // cycle 1076 : let both cars finish (car 0 idle at G, car 1 idle at F3)
        car_req(0, 3, 1);           // cycle 1137 : car 0 : stop at F2 ...
        car_req(0, 4, 1);           // cycle 1139 : ... then keep going up to F3                           (STOP -> UP)
        car_req(1, 2, 1);           // cycle 1141 : car 1 : stop at F1 ...
        car_req(1, 0, 69);          // cycle 1143 : ... then keep going down to B                          (STOP -> DOWN)

        // ---- reverse after a stop (CHECK flips the direction, then CHECK -> UP / DOWN) ----
        car_req(0, 0, 23);          // cycle 1213 : car 0 parked at F3 going up, passenger wants B        (CHECK -> DOWN)
        car_req(1, 3, 1);           // cycle 1237 : car 1 parked at B going down, passenger wants F2      (CHECK -> UP)

        // ---- car 0 again, position independent (does not depend on where car 0 ended) ----
        wait_cycles(100);           // cycle 1239 : let both cars finish
        car_req(0, 0, 150);         // cycle 1340 : send car 0 to B (from any floor, max 5 floors + dwell)
        car_req(0, 2, 1);           // cycle 1491 : car 0 : stop at F1 on the way up ...
        car_req(0, 4, 40);          // cycle 1493 : ... then keep going up to F3                           (STOP -> UP)
        car_req(0, 1, 1);           // cycle 1534 : car 0 above G : request behind, served after F3      (CHECK -> DOWN)
                                    //              (any time between leaving G and reaching F3 works)

        // ---- door kept open / faulty door sensor ----
        wait_cycles(100);           // cycle 1536 : let both cars finish
        car_req(0, 1, 150);         // cycle 1637 : send car 0 to G (from any floor)
        car_req(0, 1, 3);           // cycle 1788 : car 0 idle at G : re-open the door here     (IDLE -> STOP)
        door_hold(0, 40, 20);       // cycle 1792 : passenger stands in the door for 40 cycles : the car
                                    //              stays in STOP after the dwell until the door closes
        car_req(0, 1, 3);           // cycle 1852 : re-open the door at G again
        door_glitch(0, 40, 20);     // cycle 1856 : faulty sensor reads 1/0/1/0 : the car leaves STOP on a 0
                                    //              and sees the door open in CHECK -> waits in CHECK

        // ---- same door cases for car 1 ----
        car_req(1, 1, 150);         // cycle 1916 : send car 1 to G (from any floor)
        car_req(1, 1, 3);           // cycle 2067 : car 1 idle at G : re-open the door here     (IDLE -> STOP)
        door_hold(1, 40, 20);       // cycle 2071 : passenger in the door : STOP held after the dwell
        car_req(1, 1, 3);           // cycle 2131 : re-open the door at G again
        door_glitch(1, 40, 20);     // cycle 2135 : faulty sensor : door seen open in CHECK

        // ---- car 0 owns 8 hall calls (dispatcher pending counter, bit 3) ----
        car_req(0, 5, 1);           // cycle 2195 : car 0 to F4
        car_req(1, 1, 150);         // cycle 2197 : car 1 to G
        door_open(0, 1);            // cycle 2348 : car 0 idle at F4, door held open : stays idle (cost = distance)
        car_req(1, 0, 1);           // cycle 2350 : car 1 starts down ...
        door_open(1, 1);            // cycle 2352 : ... and is frozen by its open door : busy, going away
        hall_up(0, 1);              // cycle 2354 : 8 calls : all go to idle car 0 (the down call at G is
        hall_up(1, 1);              //              on car 1's way, so car 1 takes it)
        hall_up(2, 1);
        hall_up(3, 1);              //              (up_owner[3] goes back to car 0)
        hall_up(4, 1);
        hall_down(1, 1);
        hall_down(2, 1);
        hall_down(3, 1);
        hall_down(4, 20);           // cycle 2370 : car 0 now owns 8 calls (pending_0 = 8)
        door_close(0, 1);           // cycle 2391 : release both doors : car 0 serves its 8 calls
        door_close(1, 400);         // cycle 2393

        // ---- car 1 owns 8 hall calls (same, cars swapped) ----
        car_req(1, 5, 1);           // cycle 2794 : car 1 to F4
        car_req(0, 1, 150);         // cycle 2796 : car 0 to G
        door_open(1, 1);            // cycle 2947 : car 1 idle at F4, door held open
        car_req(0, 0, 1);           // cycle 2949 : car 0 starts down ...
        door_open(0, 1);            // cycle 2951 : ... and is frozen by its open door
        hall_up(0, 1);              // cycle 2953 : 8 calls go to idle car 1
        hall_up(1, 1);
        hall_up(2, 1);
        hall_up(3, 1);              //              (up_owner[3] -> car 1)
        hall_up(4, 1);
        hall_down(1, 1);
        hall_down(2, 1);
        hall_down(3, 1);
        hall_down(4, 20);           // cycle 2969 : car 1 now owns 8 calls (pending_1 = 8)
        door_close(1, 1);           // cycle 2990 : release both doors
        door_close(0, 400);         // cycle 2992

        // ---- up call at F2 back to car 0 (up_owner[3] 1 -> 0) ----
        car_req(0, 3, 150);         // cycle 3393 : car 0 to F2
        hall_up(3, 1);              // cycle 3544 : car 0 is idle there : it owns the call
    endtask : body

endclass : elv_corner_seq

//-----------------------------------------------------------------------------
// T8.1 / T8.2 random : num_items random presses, min_delay..max_delay apart
//-----------------------------------------------------------------------------
class elv_random_seq extends elv_base_seq;

    `uvm_object_utils(elv_random_seq)

    int unsigned num_items = 50;
    int unsigned min_delay = 20;
    int unsigned max_delay = 300;

    function new(string name = "elv_random_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        elv_sequence_item trn;
        banner($sformatf("random : %0d presses, %0d..%0d cycles apart", num_items, min_delay, max_delay));
        repeat (num_items) begin
            trn = elv_sequence_item::type_id::create("trn");
            start_item(trn);
            trn.c_delay.constraint_mode(0);                 // replace the item's default delay range
            if (!trn.randomize() with { delay inside {[min_delay:max_delay]}; })
                `uvm_error(get_type_name(), "randomization failed")
            finish_item(trn);
        end
    endtask : body

endclass : elv_random_seq

`endif // ELV_SEQUENCE_SV