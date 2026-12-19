`ifndef ELV_TEST_SV
`define ELV_TEST_SV

`include "uvm_macros.svh"
import uvm_pkg::*;
import elv_tb_pkg::*; 
//=============================================================================
// Tests of the test plan. Each test runs one sequence, then waits so the cars
// can finish; the scoreboard + the Python reference model then check the run.
//
//   test                       sequence                    test-plan rows
//   elv_reset_test             elv_reset_seq               T1.1 - T1.2
//   elv_first_response_test    elv_first_response_seq      T2.1 - T2.4
//   elv_on_the_way_test        elv_on_the_way_seq          T3.1 - T3.5
//   elv_priority_test          elv_priority_seq            T4.1 - T4.2
//   (T5.x door safety : checked by assertions SVA1 / SVA5 in every test)
//   elv_dispatcher_test        elv_dispatcher_seq          T6.1 - T6.5
//   elv_request_test           elv_request_seq             T7.1 - T7.4
//   elv_random_test            elv_random_seq (normal)     T8.1   (several seeds = T8.3)
//   elv_dense_test             elv_random_seq (bursts)     T8.2   (several seeds = T8.3)
//   elv_corner_test            elv_corner_seq              coverage corner cases (both cars)
//=============================================================================

//-----------------------------------------------------------------------------
// base test : builds the env, runs scenario(), waits for the cars to finish
//-----------------------------------------------------------------------------
class elv_base_test extends uvm_test;

    `uvm_component_utils(elv_base_test)

    elv_env      envh;
    time         settle_time = 50us;       // time after the sequence for the cars to finish

    function new(string name = "elv_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        envh = elv_env::type_id::create("envh", this);
    endfunction : build_phase

    virtual function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        uvm_top.print_topology();
    endfunction : end_of_elaboration_phase

    // each test puts its sequence here
    virtual task scenario();
    endtask : scenario

    virtual task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        phase.phase_done.set_drain_time(this, 100ns);
        scenario();
        #(settle_time);
        phase.drop_objection(this);
    endtask : run_phase

endclass : elv_base_test

//-----------------------------------------------------------------------------
// one test per directed sequence
//-----------------------------------------------------------------------------
class elv_reset_test extends elv_base_test;
    `uvm_component_utils(elv_reset_test)
    function new(string name = "elv_reset_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_reset_seq seq = elv_reset_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_reset_test

class elv_first_response_test extends elv_base_test;
    `uvm_component_utils(elv_first_response_test)
    function new(string name = "elv_first_response_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_first_response_seq seq = elv_first_response_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_first_response_test

class elv_on_the_way_test extends elv_base_test;
    `uvm_component_utils(elv_on_the_way_test)
    function new(string name = "elv_on_the_way_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_on_the_way_seq seq = elv_on_the_way_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_on_the_way_test

class elv_priority_test extends elv_base_test;
    `uvm_component_utils(elv_priority_test)
    function new(string name = "elv_priority_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_priority_seq seq = elv_priority_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_priority_test

class elv_dispatcher_test extends elv_base_test;
    `uvm_component_utils(elv_dispatcher_test)
    function new(string name = "elv_dispatcher_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_dispatcher_seq seq = elv_dispatcher_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_dispatcher_test

class elv_request_test extends elv_base_test;
    `uvm_component_utils(elv_request_test)
    function new(string name = "elv_request_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_request_seq seq = elv_request_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_request_test

//-----------------------------------------------------------------------------
// random tests
//-----------------------------------------------------------------------------
// T8.1 : long random run, normal gaps between presses
class elv_random_test extends elv_base_test;
    `uvm_component_utils(elv_random_test)
    function new(string name = "elv_random_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_random_seq seq = elv_random_seq::type_id::create("seq");
        seq.num_items = 60;
        seq.min_delay = 20;
        seq.max_delay = 300;
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_random_test

// T8.2 : dense bursts, presses 1..8 cycles apart
class elv_dense_test extends elv_base_test;
    `uvm_component_utils(elv_dense_test)
    function new(string name = "elv_dense_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_random_seq seq = elv_random_seq::type_id::create("seq");
        seq.num_items = 80;
        seq.min_delay = 1;
        seq.max_delay = 8;
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_dense_test

//-----------------------------------------------------------------------------
// coverage corner cases
//-----------------------------------------------------------------------------
class elv_corner_test extends elv_base_test;
    `uvm_component_utils(elv_corner_test)
    function new(string name = "elv_corner_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction : new
    virtual task scenario();
        elv_corner_seq seq = elv_corner_seq::type_id::create("seq");
        seq.start(envh.agenth.sqrh);
    endtask : scenario
endclass : elv_corner_test

`endif // ELV_TEST_SV