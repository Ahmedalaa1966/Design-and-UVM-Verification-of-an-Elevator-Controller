//============================================================================
// Simple testbench for elevator_controller
//  - a tiny "building" model moves the cars (drives elevators_location)
//  - doors are closed unless a test opens them
//  - a few basic scenarios with PASS / FAIL messages
//============================================================================
`timescale 1ns/1ps

module tb_elevator;

    //----------------------------------------------------------------
    // parameters
    //----------------------------------------------------------------
    localparam FLOORS_NUM  = 6;
    localparam LOC_W       = $clog2(FLOORS_NUM);
    localparam TRAVEL_TIME = 20;          // clock cycles to move one floor
    localparam CLK_PERIOD  = 10;          // 100 MHz

    //----------------------------------------------------------------
    // DUT signals
    //----------------------------------------------------------------
    logic                        i_clk;
    logic                        i_rst_n;
    logic [FLOORS_NUM-1:0]       up_call;
    logic [FLOORS_NUM-1:0]       down_call;
    logic [(2*FLOORS_NUM)-1:0]   requested_floors;
    logic [(2*LOC_W)-1:0]        elevators_location;
    logic [1:0]                  doors_status;
    logic [1:0]                  up, down, stop;

    // location of each car (easier to read)
    logic [LOC_W-1:0]            loc [2];
    assign elevators_location = {loc[1], loc[0]};

    integer errors = 0;

    //----------------------------------------------------------------
    // DUT
    //----------------------------------------------------------------
    elevator_controller #(.FLOORS_NUM(FLOORS_NUM)) dut (
        .i_clk              (i_clk),
        .i_rst_n            (i_rst_n),
        .up_call            (up_call),
        .down_call          (down_call),
        .requested_floors   (requested_floors),
        .elevators_location (elevators_location),
        .doors_status       (doors_status),
        .up                 (up),
        .down               (down),
        .stop               (stop)
    );

    //----------------------------------------------------------------
    // clock
    //----------------------------------------------------------------
    initial i_clk = 0;
    always #(CLK_PERIOD/2) i_clk = ~i_clk;

    //----------------------------------------------------------------
    // building model : moves each car one floor every TRAVEL_TIME
    // cycles while up or down is asserted
    //----------------------------------------------------------------
    integer travel_cnt [2];

    always @(posedge i_clk) begin
        for (int e = 0; e < 2; e++) begin
            if (up[e] || down[e]) begin
                if (travel_cnt[e] == TRAVEL_TIME-1) begin
                    travel_cnt[e] <= 0;
                    if (up[e])   loc[e] <= loc[e] + 1;
                    else         loc[e] <= loc[e] - 1;
                end else begin
                    travel_cnt[e] <= travel_cnt[e] + 1;
                end
            end else begin
                travel_cnt[e] <= 0;
            end
        end
    end

    //----------------------------------------------------------------
    // monitor : print every time a car stops at a floor
    //----------------------------------------------------------------
    logic [1:0] stop_d;
    always @(posedge i_clk) begin
        stop_d <= stop;
        for (int e = 0; e < 2; e++)
            if (stop[e] && !stop_d[e])
                $display("[%0t] car %0d stopped at floor %0d", $time, e, loc[e]);
    end

    //----------------------------------------------------------------
    // tasks
    //----------------------------------------------------------------
    // press a hall up button for one clock
    task automatic press_up(input int floor);
        @(negedge i_clk) up_call[floor] = 1'b1;
        @(negedge i_clk) up_call[floor] = 1'b0;
    endtask

    // press a hall down button for one clock
    task automatic press_down(input int floor);
        @(negedge i_clk) down_call[floor] = 1'b1;
        @(negedge i_clk) down_call[floor] = 1'b0;
    endtask

    // press a button inside a car for one clock
    task automatic press_car(input int car, input int floor);
        @(negedge i_clk) requested_floors[car*FLOORS_NUM + floor] = 1'b1;
        @(negedge i_clk) requested_floors[car*FLOORS_NUM + floor] = 1'b0;
    endtask

    // wait until a car stops at a floor (with timeout) and report
    task automatic expect_stop(input int car, input int floor, input string name);
        int cycles;
        cycles = 0;
        while (!(stop[car] && loc[car] == floor) && cycles < 2000) begin
            @(posedge i_clk);
            cycles++;
        end
        if (cycles < 2000)
            $display("PASS : %s (car %0d at floor %0d)", name, car, floor);
        else begin
            $display("FAIL : %s (car %0d never stopped at floor %0d)", name, car, floor);
            errors++;
        end
    endtask

    // wait until a car is not stopped any more (doors closed, leaving)
    task automatic wait_leave(input int car);
        while (stop[car]) @(posedge i_clk);
    endtask

    //----------------------------------------------------------------
    // assertion-like check : a car must never move with its door open
    //----------------------------------------------------------------
    always @(posedge i_clk) begin
        for (int e = 0; e < 2; e++)
            if (doors_status[e] && (up[e] || down[e])) begin
                $display("FAIL : car %0d moving with door open at %0t", e, $time);
                errors++;
            end
    end

    //----------------------------------------------------------------
    // test sequence
    //----------------------------------------------------------------
    initial begin
        // initial values : both cars on the Ground floor (index 1)
        i_rst_n          = 0;
        up_call          = '0;
        down_call        = '0;
        requested_floors = '0;
        doors_status     = '0;
        loc[0]           = 1;
        loc[1]           = 1;
        travel_cnt[0]    = 0;
        travel_cnt[1]    = 0;

        repeat (3) @(posedge i_clk);
        i_rst_n = 1;
        repeat (2) @(posedge i_clk);

        //------------------------------------------------------------
        $display("\n--- Test 1 : hall call, both cars idle (tie -> car 0) ---");
        press_down(5);
        expect_stop(0, 5, "car 0 answers down call at floor 5");
        wait_leave(0);

        //------------------------------------------------------------
        $display("\n--- Test 2 : second hall call goes to the idle car 1 ---");
        press_up(0);
        expect_stop(1, 0, "car 1 answers up call at floor 0");
        wait_leave(1);

        //------------------------------------------------------------
        $display("\n--- Test 3 : internal requests + stops on the way ---");
        press_car(0, 1);              // passenger in car 0 -> Ground
        press_car(1, 4);              // passenger in car 1 -> floor 4
        repeat (30) @(posedge i_clk); // let cars start moving
        press_down(3);                // car 0 going down should stop here
        press_up(2);                  // car 1 going up should stop here
        expect_stop(1, 2, "car 1 stops on the way for up call at 2");
        expect_stop(0, 3, "car 0 stops on the way for down call at 3");
        expect_stop(1, 4, "car 1 reaches its requested floor 4");
        expect_stop(0, 1, "car 0 reaches its requested floor 1");
        wait_leave(0);
        wait_leave(1);

        //------------------------------------------------------------
        $display("\n--- Test 4 : request on the same floor opens the door ---");
        press_car(0, 1);              // car 0 is already at floor 1
        expect_stop(0, 1, "car 0 opens door on its own floor");
        wait_leave(0);

        //------------------------------------------------------------
        $display("\n--- Test 5 : door open -> car must not move ---");
        doors_status[0] = 1'b1;       // door of car 0 held open
        press_car(0, 4);
        repeat (100) @(posedge i_clk);
        if (loc[0] == 1)
            $display("PASS : car 0 did not move while door was open");
        else begin
            $display("FAIL : car 0 moved while door was open");
            errors++;
        end
        doors_status[0] = 1'b0;       // close the door
        expect_stop(0, 4, "car 0 moves after door closes");

        //------------------------------------------------------------
        repeat (50) @(posedge i_clk);
        if (errors == 0) $display("\n===== ALL TESTS PASSED =====\n");
        else             $display("\n===== %0d TEST(S) FAILED =====\n", errors);
        $stop;
    end

endmodule