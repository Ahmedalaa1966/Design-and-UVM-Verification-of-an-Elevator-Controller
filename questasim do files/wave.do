onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -expand -group TB /tb_elevator/i_clk
add wave -noupdate -expand -group TB /tb_elevator/i_rst_n
add wave -noupdate -expand -group TB /tb_elevator/up_call
add wave -noupdate -expand -group TB /tb_elevator/down_call
add wave -noupdate -expand -group TB /tb_elevator/requested_floors
add wave -noupdate -expand -group TB /tb_elevator/elevators_location
add wave -noupdate -expand -group TB /tb_elevator/doors_status
add wave -noupdate -expand -group TB /tb_elevator/up
add wave -noupdate -expand -group TB /tb_elevator/down
add wave -noupdate -expand -group TB /tb_elevator/stop
add wave -noupdate -expand -group TB /tb_elevator/errors
add wave -noupdate -expand -group TB /tb_elevator/stop_d
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_clk
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_rst_n
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_car_req
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_hall_up
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_hall_dn
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_location
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i_door_open
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_up
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_down
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_stop
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_idle
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_dir
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_served_up
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/o_served_dn
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/i
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/m
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/current_state
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/next_state
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/arrived
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/car_above
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/car_below
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/car_here
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/hall_above
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/hall_below
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/up_here
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/dn_here
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/req_clear
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/car_r
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/above_mask
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/below_mask
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/here_mask
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/dir
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/next_dir
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/dwell_done
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/last_loc
add wave -noupdate -group {Elivator 0} /tb_elevator/dut/elevator_0/door_counter
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_clk
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_rst_n
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_car_req
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_hall_up
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_hall_dn
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_location
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i_door_open
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_up
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_down
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_stop
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_idle
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_dir
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_served_up
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/o_served_dn
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/i
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/m
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/current_state
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/next_state
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/arrived
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/car_above
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/car_below
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/car_here
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/hall_above
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/hall_below
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/up_here
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/dn_here
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/req_clear
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/car_r
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/above_mask
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/below_mask
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/here_mask
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/dir
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/next_dir
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/dwell_done
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/last_loc
add wave -noupdate -group {Elivator 1} /tb_elevator/dut/elevator_1/door_counter
add wave -noupdate -group control /tb_elevator/dut/i_clk
add wave -noupdate -group control /tb_elevator/dut/i_rst_n
add wave -noupdate -group control /tb_elevator/dut/up_call
add wave -noupdate -group control /tb_elevator/dut/down_call
add wave -noupdate -group control /tb_elevator/dut/requested_floors
add wave -noupdate -group control /tb_elevator/dut/elevators_location
add wave -noupdate -group control /tb_elevator/dut/doors_status
add wave -noupdate -group control /tb_elevator/dut/up
add wave -noupdate -group control /tb_elevator/dut/down
add wave -noupdate -group control /tb_elevator/dut/stop
add wave -noupdate -group control /tb_elevator/dut/f
add wave -noupdate -group control /tb_elevator/dut/up_call_w
add wave -noupdate -group control /tb_elevator/dut/down_call_w
add wave -noupdate -group control /tb_elevator/dut/loc_0
add wave -noupdate -group control /tb_elevator/dut/loc_1
add wave -noupdate -group control /tb_elevator/dut/hall_up_0
add wave -noupdate -group control /tb_elevator/dut/hall_dn_0
add wave -noupdate -group control /tb_elevator/dut/hall_up_1
add wave -noupdate -group control /tb_elevator/dut/hall_dn_1
add wave -noupdate -group control /tb_elevator/dut/served_up_0
add wave -noupdate -group control /tb_elevator/dut/served_dn_0
add wave -noupdate -group control /tb_elevator/dut/served_up_1
add wave -noupdate -group control /tb_elevator/dut/served_dn_1
add wave -noupdate -group control /tb_elevator/dut/idle_0
add wave -noupdate -group control /tb_elevator/dut/idle_1
add wave -noupdate -group control /tb_elevator/dut/dir_0
add wave -noupdate -group control /tb_elevator/dut/dir_1
add wave -noupdate -group control /tb_elevator/dut/fsm_up
add wave -noupdate -group control /tb_elevator/dut/fsm_down
add wave -noupdate -group control /tb_elevator/dut/fsm_stop
add wave -noupdate -group control /tb_elevator/dut/hall_up_r
add wave -noupdate -group control /tb_elevator/dut/hall_dn_r
add wave -noupdate -group control /tb_elevator/dut/up_owner
add wave -noupdate -group control /tb_elevator/dut/dn_owner
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {0 ps} {4908750 ps}
