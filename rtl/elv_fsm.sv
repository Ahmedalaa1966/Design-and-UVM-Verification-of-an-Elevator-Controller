module elevator_fsm #(parameter FLOORS_NUM = 6, SCALING_RATIO = 10000000)(
    input  logic                             i_clk       ,     // system clock
    input  logic                             i_rst_n     ,     // active low asynchronous reset
    input  logic [FLOORS_NUM-1:0]            i_car_req   ,     // floor requests from the passengers inside the car
    input  logic [FLOORS_NUM-1:0]            i_hall_up   ,     // up hall calls owned by this car (from the dispatcher)
    input  logic [FLOORS_NUM-1:0]            i_hall_dn   ,     // down hall calls owned by this car (from the dispatcher)
    input  logic [($clog2(FLOORS_NUM))-1:0]  i_location  ,     // current floor from the position sensor
    input  logic                             i_door_open ,     // door status (1 = open, 0 = closed)
    output logic                             o_up        ,     // command: move up
    output logic                             o_down      ,     // command: move down
    output logic                             o_stop      ,     // command: parked at a floor
    output logic                             o_idle      ,     // the car is idle (to the dispatcher)
    output logic                             o_dir       ,     // current direction (to the dispatcher)
    output logic [FLOORS_NUM-1:0]            o_served_up ,     // up hall calls served (to the dispatcher)
    output logic [FLOORS_NUM-1:0]            o_served_dn       // down hall calls served (to the dispatcher)
);

    // parameters
    localparam COUNT_TIME = (100000000)/SCALING_RATIO;         // door dwell time (cycles) for a 100 MHz clock
    localparam DIR_UP     = 1'b1,                              // direction encoding : up
               DIR_DOWN   = 1'b0;                              // direction encoding : down


    // FSM states : output-encoded (glitch-free outputs)
    // bit [0] = o_up , bit [1] = o_down , bit [2] = o_stop  -> each output is its own flip-flop
    // bit [3] only tells apart the two states whose outputs are all 0 (IDLE and CHECK)
    typedef enum logic [3:0] {
        //            [3] stop down up
        IDLE   = 4'b0_0_0_0,                                     // the car has no work
        UP     = 4'b0_0_0_1,                                     // the car is moving up
        DOWN   = 4'b0_0_1_0,                                     // the car is moving down
        STOP   = 4'b0_1_0_0,                                     // parked at a floor, door dwell
        CHECK  = 4'b1_0_0_0                                      // decides what to do after a stop (uses dir)
    } state_t;

    // keep this encoding in synthesis (otherwise the tool may re-encode the FSM
    // and the outputs would be decoded again). Vivado attribute; other tools have their own.
    (* fsm_encoding = "none" *)
    state_t                              current_state      ;     // current FSM state
    state_t                              next_state         ;     // next FSM state

    // internal signals
    logic                                arrived            ;     // the car reached a new floor
    logic                                car_above          ;     // internal request above the current floor
    logic                                car_below          ;     // internal request below the current floor
    logic                                car_here           ;     // internal request at the current floor
    logic                                hall_above         ;     // hall call (either direction) above
    logic                                hall_below         ;     // hall call (either direction) below
    logic                                up_here            ;     // up hall call at the current floor
    logic                                dn_here            ;     // down hall call at the current floor
    logic [FLOORS_NUM-1:0]               car_r              ;     // registered internal requests (a register is needed because an input cannot be modified)
    logic [FLOORS_NUM-1:0]               above_mask         ;     // floors above the car
    logic [FLOORS_NUM-1:0]               below_mask         ;     // floors below the car
    logic [FLOORS_NUM-1:0]               here_mask          ;     // the current floor
    logic [FLOORS_NUM-1:0]               stop_here          ;     // the current floor while parked in STOP (else 0)
    logic                                dir                ;     // current direction (1 = up, 0 = down)
    logic                                next_dir           ;     // next direction
    logic                                dwell_done         ;     // door dwell time finished
    logic [($clog2(FLOORS_NUM))-1:0]     last_loc           ;     // previous location (arrival detection)
    logic [($clog2(COUNT_TIME+1))-1:0]   door_counter       ;     // cycles spent in STOP

    // the same flags seen in the direction of travel (used by the CHECK state)
    logic                                car_ahead          ;     // internal request ahead
    logic                                car_behind         ;     // internal request behind
    logic                                hall_ahead         ;     // hall call ahead
    logic                                hall_behind        ;     // hall call behind
    logic                                same_here          ;     // hall call here, in the direction of travel
    logic                                opp_here           ;     // hall call here, in the opposite direction


    // classify every floor relative to the car's current location
    //   here  : one-hot decode of the location        e.g. loc 3 -> 001000
    //   below : every bit under the one-hot bit       001000 - 1 = 000111
    //   above : everything that is neither             ~(001000 | 000111) = 110000
    assign here_mask  = FLOORS_NUM'(1) << i_location;
    assign below_mask = here_mask - 1'b1;
    assign above_mask = ~(here_mask | below_mask);


    // summary flags
    assign arrived    = (i_location != last_loc)                   ;     // indicator that a new floor has been reached
    assign car_above  = |(car_r & above_mask)                      ;     // car request above : the elevator keeps going up and the FSM stays in UP
    assign car_below  = |(car_r & below_mask)                      ;     // car request below : the elevator keeps going down and the FSM stays in DOWN
    assign car_here   = |(car_r & here_mask)                       ;     // car request for the current floor
    assign hall_above = |((i_hall_up | i_hall_dn) & above_mask)    ;     // hall call above : the elevator keeps going up and the FSM stays in UP
    assign hall_below = |((i_hall_up | i_hall_dn) & below_mask)    ;     // hall call below : the elevator keeps going down and the FSM stays in DOWN
    assign up_here    = |(i_hall_up & here_mask)                   ;     // up hall call at the current floor
    assign dn_here    = |(i_hall_dn & here_mask)                   ;     // down hall call at the current floor

    // direction-relative flags : "ahead" means in the direction of travel
    assign car_ahead   = (dir == DIR_UP) ? car_above  : car_below  ;
    assign car_behind  = (dir == DIR_UP) ? car_below  : car_above  ;
    assign hall_ahead  = (dir == DIR_UP) ? hall_above : hall_below ;
    assign hall_behind = (dir == DIR_UP) ? hall_below : hall_above ;
    assign same_here   = (dir == DIR_UP) ? up_here    : dn_here    ;
    assign opp_here    = (dir == DIR_UP) ? dn_here    : up_here    ;

    // floor being served : the current floor while parked in STOP, otherwise nothing.
    // one signal shared by the car-request clear and the served hall calls.
    // STOP is the only state with bit [2] set, so one flip-flop bit is enough to detect it.
    assign stop_here   = {FLOORS_NUM{current_state[2]}} & here_mask;

    // while parked : report the hall call of this floor that matches the direction of travel
    assign o_served_up = (dir == DIR_UP)   ? (i_hall_up & stop_here) : 'b0;
    assign o_served_dn = (dir == DIR_DOWN) ? (i_hall_dn & stop_here) : 'b0;

    assign o_idle = (current_state == IDLE);                             // idle status to the dispatcher
    assign o_dir  = dir;                                                 // direction to the dispatcher


    // registered internal requests : set by a button press, cleared while parked at that floor
    // (the clear wins, so a press for the floor where the car is parked is ignored)
    always_ff @ (posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            car_r <= 'b0;
        end else begin
            car_r <= (car_r | i_car_req) & ~stop_here;
        end
    end


    // last location (arrival detection)
    always_ff @ (posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            last_loc <= 'b0;
        end else begin
            last_loc <= i_location;
        end
    end

    // dwell time finished (door counter reached its end)
    assign dwell_done = (door_counter == COUNT_TIME-1);


    // STATE REGISTER (sequential logic)
    always_ff @ (posedge i_clk or negedge i_rst_n) begin
        if (!i_rst_n) begin
            current_state   <= IDLE;
            dir             <= DIR_UP;
            door_counter    <= 'b0;
        end else begin
            current_state   <= next_state;
            dir             <= next_dir;

            if ((current_state == STOP) && (next_state == STOP)) begin   // count only while staying in STOP
                if (!dwell_done)                                         // and hold at the end value
                    door_counter <= door_counter + 1'b1;
            end else begin
                door_counter <= 'b0;
            end
        end
    end


    // NEXT STATE LOGIC (combinational logic)
    always_comb begin
        // defaults : stay in the same state, keep the same direction
        next_state = current_state;
        next_dir   = dir;

        case (current_state)

            // IDLE : no work. Respond to the first request.
            IDLE: begin
                if (car_here || up_here || dn_here) begin                // request on my floor -> open
                    next_state = STOP;
                    if (up_here)                                         // up has priority if both
                        next_dir = DIR_UP;
                    else if (dn_here)
                        next_dir = DIR_DOWN;
                end else if (!i_door_open) begin                         // never move with the door open
                    if (car_above || (!car_below && hall_above)) begin   // car requests first
                        next_state = UP;
                        next_dir   = DIR_UP;
                    end else if (car_below || hall_below) begin
                        next_state = DOWN;
                        next_dir   = DIR_DOWN;
                    end
                end
            end

            // UP : moving up. On every new floor decide whether to stop.
            // (a request ahead is only cleared by this car stopping there, so with legal
            //  inputs the car always stops before "nothing left ahead" : no CHECK exit needed)
            UP: begin
                if (arrived) begin
                    if (car_here || up_here) begin                       // internal req / up call here
                        next_state = STOP;
                    end else if (!(car_above || hall_above) && dn_here) begin   // nothing left above : turn-around floor
                        next_dir   = DIR_DOWN;
                        next_state = STOP;
                    end
                end
            end

            // DOWN : moving down. On every new floor decide whether to stop.
            // (a request ahead is only cleared by this car stopping there, so with legal
            //  inputs the car always stops before "nothing left ahead" : no CHECK exit needed)
            DOWN: begin
                if (arrived) begin
                    if (car_here || dn_here) begin                       // internal req / down call here
                        next_state = STOP;
                    end else if (!(car_below || hall_below) && up_here) begin   // nothing left below : turn-around floor
                        next_dir   = DIR_UP;
                        next_state = STOP;
                    end
                end
            end

            // STOP : parked at a floor, door dwell.
            // When the dwell is over and the door is closed :
            //  - work ahead in the same direction -> leave directly in UP / DOWN (saves one CHECK cycle)
            //    (same priority as CHECK : car requests ahead first, hall calls ahead only if no car
            //     request is waiting behind)
            //  - anything else (reverse, opposite call here, idle) -> CHECK decides
            // car_here / same_here are always 0 here : they are cleared by stop_here while parked.
            STOP: begin
                if (dwell_done && !i_door_open) begin                    // time over and door closed
                    if (car_ahead || (!car_behind && hall_ahead)) begin  // keep going the same way
                        if (dir == DIR_UP) next_state = UP;
                        else               next_state = DOWN;
                    end else begin
                        next_state = CHECK;                              // reverse / opposite call / idle
                    end
                end
            end

            // CHECK : stopped, decide the next move relative to the direction of travel.
            // Priority : re-open -> car requests ahead -> car requests behind (reverse)
            //            -> hall calls ahead -> opposite call here -> hall calls behind -> idle
            CHECK: begin
                if (car_here || same_here) begin
                    next_state = STOP;                                   // re-open on this floor
                end else if (i_door_open) begin
                    next_state = CHECK;                                  // door open -> don't move
                end else if (car_ahead) begin                            // keep going
                    if (dir == DIR_UP) next_state = UP;
                    else               next_state = DOWN;
                end else if (car_behind) begin
                    next_dir   = ~dir;                                   // reverse for internal req,
                    next_state = CHECK;                                  // decide again next cycle
                end else if (hall_ahead) begin                           // waiting calls ahead
                    if (dir == DIR_UP) next_state = UP;
                    else               next_state = DOWN;
                end else if (opp_here) begin
                    next_dir   = ~dir;                                   // opposite call on this floor
                    next_state = STOP;
                end else if (hall_behind) begin
                    next_dir   = ~dir;                                   // waiting calls behind -> reverse
                    next_state = CHECK;
                end else begin
                    next_state = IDLE;                                   // no work
                end
            end

            default: begin
                next_state = IDLE;
            end
        endcase
    end


    // OUTPUT LOGIC (Moore outputs, glitch-free)
    // each output is taken straight from its own bit of the state register (a flip-flop)
    always_comb begin
        o_up   = current_state[0];
        o_down = current_state[1];
        o_stop = current_state[2];
    end

endmodule