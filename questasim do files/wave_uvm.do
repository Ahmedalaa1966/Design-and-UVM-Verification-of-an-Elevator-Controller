onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -group tb_top /tb_top/clk
add wave -noupdate -group tb_top /tb_top/stop_d
add wave -noupdate -group ELV_IF -radix binary /tb_top/elv_vif/up_call
add wave -noupdate -group ELV_IF -radix binary /tb_top/elv_vif/down_call
add wave -noupdate -group ELV_IF -radix binary /tb_top/elv_vif/requested_floors
add wave -noupdate -group ELV_IF -radix binary /tb_top/elv_vif/elevators_location
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/i_clk
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/i_rst_n
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/i_car_req
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/i_hall_up
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/i_hall_dn
add wave -noupdate -group ELV0 -color Red -itemcolor Red -radix unsigned /tb_top/dut/elevator_0/i_location
add wave -noupdate -group ELV0 -color Gold -itemcolor Gold /tb_top/dut/elevator_0/i_door_open
add wave -noupdate -group ELV0 -color White /tb_top/dut/elevator_0/current_state
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/next_state
add wave -noupdate -group ELV0 -color Cyan -itemcolor Cyan /tb_top/dut/elevator_0/dir
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/o_up
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/o_down
add wave -noupdate -group ELV0 -color Magenta -itemcolor Magenta /tb_top/dut/elevator_0/up_here
add wave -noupdate -group ELV0 -color Magenta -itemcolor Magenta /tb_top/dut/elevator_0/dn_here
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/o_stop
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/o_idle
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/o_dir
add wave -noupdate -group ELV0 -color {Orange Red} -itemcolor {Orange Red} -radix binary /tb_top/dut/elevator_0/car_r
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/o_served_up
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/o_served_dn
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/arrived
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/car_above
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/car_below
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/car_here
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/hall_above
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/hall_below
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/req_clear
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/above_mask
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/below_mask
add wave -noupdate -group ELV0 -radix binary /tb_top/dut/elevator_0/here_mask
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/next_dir
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/dwell_done
add wave -noupdate -group ELV0 -radix decimal /tb_top/dut/elevator_0/last_loc
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/m
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/i
add wave -noupdate -group ELV0 /tb_top/dut/elevator_0/door_counter
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/i_clk
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/i_rst_n
add wave -noupdate -group ELV1 -radix binary /tb_top/dut/elevator_1/i_car_req
add wave -noupdate -group ELV1 -radix binary /tb_top/dut/elevator_1/i_hall_up
add wave -noupdate -group ELV1 -radix binary /tb_top/dut/elevator_1/i_hall_dn
add wave -noupdate -group ELV1 -color Red -itemcolor Red -radix unsigned /tb_top/dut/elevator_1/i_location
add wave -noupdate -group ELV1 -color White /tb_top/dut/elevator_1/current_state
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/next_state
add wave -noupdate -group ELV1 -color Gray90 /tb_top/dut/elevator_1/dir
add wave -noupdate -group ELV1 -color Gold -itemcolor Gold /tb_top/dut/elevator_1/i_door_open
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/o_up
add wave -noupdate -group ELV1 -color Magenta -itemcolor Magenta /tb_top/dut/elevator_1/up_here
add wave -noupdate -group ELV1 -color Magenta -itemcolor Magenta /tb_top/dut/elevator_1/dn_here
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/o_down
add wave -noupdate -group ELV1 -color Gold -itemcolor Gold /tb_top/dut/elevator_1/o_stop
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/o_idle
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/o_dir
add wave -noupdate -group ELV1 -color {Orange Red} -itemcolor {Orange Red} -radix binary /tb_top/dut/elevator_1/car_r
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/o_served_up
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/o_served_dn
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/arrived
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/car_above
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/car_below
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/car_here
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/hall_above
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/hall_below
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/req_clear
add wave -noupdate -group ELV1 -radix binary /tb_top/dut/elevator_1/above_mask
add wave -noupdate -group ELV1 -radix binary /tb_top/dut/elevator_1/below_mask
add wave -noupdate -group ELV1 -radix binary /tb_top/dut/elevator_1/here_mask
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/next_dir
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/dwell_done
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/i
add wave -noupdate -group ELV1 /tb_top/dut/elevator_1/m
add wave -noupdate -group ELV1 -radix unsigned /tb_top/dut/elevator_1/last_loc
add wave -noupdate -group ELV1 -radix unsigned /tb_top/dut/elevator_1/door_counter
add wave -noupdate -group controller /tb_top/elv_vif/clk
add wave -noupdate -group controller /tb_top/elv_vif/rst_n
add wave -noupdate -group controller -color {Dark Orchid} -itemcolor {Dark Orchid} -radix binary /tb_top/elv_vif/down
add wave -noupdate -group controller -color {Dark Orchid} -itemcolor {Dark Orchid} -radix binary /tb_top/elv_vif/up
add wave -noupdate -group controller -color {Dark Orchid} -itemcolor {Dark Orchid} -radix binary /tb_top/elv_vif/doors_status
add wave -noupdate -group controller -radix binary /tb_top/dut/up_call_w
add wave -noupdate -group controller -radix binary /tb_top/dut/down_call_w
add wave -noupdate -group controller -color Gold -itemcolor Gold -radix unsigned /tb_top/dut/loc_0
add wave -noupdate -group controller -color Gold -itemcolor Gold -radix unsigned /tb_top/dut/loc_1
add wave -noupdate -group controller -radix binary /tb_top/dut/hall_up_0
add wave -noupdate -group controller -radix binary /tb_top/dut/hall_dn_0
add wave -noupdate -group controller -color {Violet Red} -itemcolor {Violet Red} -radix binary /tb_top/elv_vif/stop
add wave -noupdate -group controller -radix binary /tb_top/dut/hall_up_1
add wave -noupdate -group controller -radix binary /tb_top/dut/hall_dn_1
add wave -noupdate -group controller -color Red -itemcolor Red /tb_top/dut/dir_1
add wave -noupdate -group controller -color Red -itemcolor Red /tb_top/dut/dir_0
add wave -noupdate -group controller -radix binary /tb_top/dut/served_up_0
add wave -noupdate -group controller -radix binary /tb_top/dut/served_dn_0
add wave -noupdate -group controller -radix binary /tb_top/dut/served_up_1
add wave -noupdate -group controller -radix binary /tb_top/dut/served_dn_1
add wave -noupdate -group controller /tb_top/dut/idle_0
add wave -noupdate -group controller /tb_top/dut/idle_1
add wave -noupdate -group controller -radix binary /tb_top/dut/fsm_up
add wave -noupdate -group controller -radix binary /tb_top/dut/fsm_down
add wave -noupdate -group controller -radix binary /tb_top/dut/fsm_stop
add wave -noupdate -group controller -radix binary /tb_top/dut/hall_up_r
add wave -noupdate -group controller -radix binary /tb_top/dut/hall_dn_r
add wave -noupdate -group controller -radix binary /tb_top/dut/up_owner
add wave -noupdate -group controller -radix binary /tb_top/dut/dn_owner
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {382 ns} 0}
quietly wave cursor active 1
configure wave -namecolwidth 159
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
WaveRestoreZoom {225 ns} {2612 ns}
