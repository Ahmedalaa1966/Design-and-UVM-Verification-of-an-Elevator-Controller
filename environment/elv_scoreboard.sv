`ifndef ELV_SCOREBOARD_SV
`define ELV_SCOREBOARD_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 

// Simple reference model:
//  - keeps a list of pending requests (car buttons per car, hall calls per floor)
//  - a request is SERVED when a car stops at that floor (car request: only that car,
//    hall call: any car). If a car is already stopped at that floor when the button
//    is pressed, the request is served immediately.
//  - at the end of the test, any request still pending is an ERROR (never served).
//  - hall-call direction is not checked here (basic model).
//  - a RESET in the middle of a test clears every pending request (they are lost).
//
// It also writes two log files for the Python reference model (elv_ref_model.py):
//  - stim_log.txt  : every button press  -> "<cycle> <HALL_UP|HALL_DOWN|CAR_REQ> <car> <floor>"
//                    and every reset cycle -> "<cycle> RESET 0 0"
//                    and every forced door  -> "<cycle> DOOR_ON|DOOR_OFF <car> 0"
//  - rtl_stops.txt : every stop of a car -> "<cycle> <car> <floor>"
// After the simulation:  python3 elv_ref_model.py stim_log.txt rtl_stops.txt
class elv_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(elv_scoreboard)

    uvm_analysis_export   #(elv_sequence_item) analysis_export;
    uvm_tlm_analysis_fifo #(elv_sequence_item) fifo;

    localparam FLOORS_NUM = 6;

    int error_count;
    int pass_count;

    // reference model state
    bit car_pending [2][FLOORS_NUM];        // car buttons not served yet
    bit up_pending     [FLOORS_NUM];        // hall UP calls not served yet
    bit dn_pending     [FLOORS_NUM];        // hall DOWN calls not served yet
    int stopped_at  [2];                    // floor where each car is stopped (-1 = not stopped)

    // log files for the Python reference model
    string stim_file = "stim_log.txt";
    string stop_file = "rtl_stops.txt";
    int    stim_fd;
    int    stop_fd;

    function new(string name = "elv_scoreboard", uvm_component parent = null);
        super.new(name, parent);
        error_count = 0;
        pass_count  = 0;
    endfunction : new

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        analysis_export = new("analysis_export", this);
        fifo            = new("fifo", this);
        stopped_at      = '{-1, -1};

        // open the log files for the Python reference model
        stim_fd = $fopen(stim_file, "w");
        stop_fd = $fopen(stop_file, "w");
        if (stim_fd == 0 || stop_fd == 0)
            `uvm_fatal(get_type_name(), "cannot open the reference-model log files")
        $fdisplay(stim_fd, "# cycle kind car floor");
        $fdisplay(stop_fd, "# cycle car floor");

        `uvm_info(get_type_name(), "elv scoreboard build phase", UVM_LOW)
    endfunction : build_phase

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        analysis_export.connect(fifo.analysis_export);
    endfunction : connect_phase

    virtual task run_phase(uvm_phase phase);
        elv_sequence_item trn;
        forever begin
            fifo.get(trn);
            log_for_ref_model(trn);
            case (trn.kind)
                CAR_REQ: begin
                    if (stopped_at[trn.car] == trn.floor) served(trn.car, trn.floor, "car request (already there)");
                    else car_pending[trn.car][trn.floor] = 1;
                end
                HALL_UP: begin
                    if (trn.floor == FLOORS_NUM-1)                                    // T7.3 no such button
                        `uvm_info(get_type_name(), "UP press on the top floor ignored (no such button)", UVM_LOW)
                    else if (car_stopped_at(trn.floor)) served(-1, trn.floor, "hall UP (car already there)");
                    else up_pending[trn.floor] = 1;
                end
                HALL_DOWN: begin
                    if (trn.floor == 0)                                               // T7.3 no such button
                        `uvm_info(get_type_name(), "DOWN press in the basement ignored (no such button)", UVM_LOW)
                    else if (car_stopped_at(trn.floor)) served(-1, trn.floor, "hall DOWN (car already there)");
                    else dn_pending[trn.floor] = 1;
                end
                CAR_STOP: begin
                    stopped_at[trn.car] = trn.floor;
                    serve_floor(trn.car, trn.floor);
                end
                CAR_LEAVE: begin
                    stopped_at[trn.car] = -1;
                end
                RESET: begin                                                          // every request is lost on reset
                    foreach (car_pending[e, f]) car_pending[e][f] = 0;
                    up_pending = '{default:0};
                    dn_pending = '{default:0};
                    stopped_at = '{-1, -1};
                    `uvm_info(get_type_name(), "reset in the middle of the test : all pending requests cleared", UVM_LOW)
                end
                default : ;
            endcase
        end
    endtask : run_phase

    // write presses and stops in the format the Python reference model reads
    function void log_for_ref_model(elv_sequence_item trn);
        case (trn.kind)
            HALL_UP, HALL_DOWN, CAR_REQ, RESET, DOOR_ON, DOOR_OFF :
                $fdisplay(stim_fd, "%0d %s %0d %0d", trn.cycle, trn.kind.name(), trn.car, trn.floor);
            CAR_STOP :
                $fdisplay(stop_fd, "%0d %0d %0d", trn.cycle, trn.car, trn.floor);
            default : ;
        endcase
    endfunction : log_for_ref_model

    // close the log files at the very end of the simulation
    virtual function void final_phase(uvm_phase phase);
        super.final_phase(phase);
        $fclose(stim_fd);
        $fclose(stop_fd);
        `uvm_info(get_type_name(),
                  $sformatf("reference-model logs written: %s , %s", stim_file, stop_file), UVM_LOW)
    endfunction : final_phase

    // a car stopped at a floor : clear everything it serves there
    function void serve_floor(int car, int floor);
        bit any = 0;
        if (car_pending[car][floor]) begin car_pending[car][floor] = 0; served(car, floor, "car request"); any = 1; end
        if (up_pending[floor])       begin up_pending[floor]       = 0; served(car, floor, "hall UP");     any = 1; end
        if (dn_pending[floor])       begin dn_pending[floor]       = 0; served(car, floor, "hall DOWN");   any = 1; end
        if (!any)
            `uvm_info(get_type_name(),
                      $sformatf("car %0d stopped at floor %0d with no pending request (re-open / turn-around)", car, floor),
                      UVM_MEDIUM)
    endfunction : serve_floor

    function bit car_stopped_at(int floor);
        return (stopped_at[0] == floor) || (stopped_at[1] == floor);
    endfunction : car_stopped_at

    function void served(int car, int floor, string what);
        pass_count++;
        `uvm_info(get_type_name(), $sformatf("SERVED %s at floor %0d (car %0d)", what, floor, car), UVM_LOW)
    endfunction : served

    // end of test : nothing may be left pending
    virtual function void check_phase(uvm_phase phase);
        super.check_phase(phase);
        for (int f = 0; f < FLOORS_NUM; f++) begin
            for (int e = 0; e < 2; e++)
                if (car_pending[e][f]) begin
                    error_count++;
                    `uvm_error(get_type_name(), $sformatf("car %0d request to floor %0d never served", e, f))
                end
            if (up_pending[f]) begin
                error_count++;
                `uvm_error(get_type_name(), $sformatf("hall UP call at floor %0d never served", f))
            end
            if (dn_pending[f]) begin
                error_count++;
                `uvm_error(get_type_name(), $sformatf("hall DOWN call at floor %0d never served", f))
            end
        end
    endfunction : check_phase

    virtual function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("PASS_COUNT",  $sformatf("pass count  = %0d", pass_count),  UVM_LOW)
        `uvm_info("ERROR_COUNT", $sformatf("error count = %0d", error_count), UVM_LOW)
        if (error_count == 0) `uvm_info(get_type_name(), "TEST PASSED", UVM_NONE)
        else                  `uvm_info(get_type_name(), "TEST FAILED", UVM_NONE)
    endfunction : report_phase

endclass : elv_scoreboard

`endif // ELV_SCOREBOARD_SV