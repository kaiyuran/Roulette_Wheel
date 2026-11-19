onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLOCK_50 /testbench/CLOCK_50
add wave -noupdate -label reset /testbench/reset
add wave -noupdate -label unique_key_pressed /testbench/unique_key_pressed
add wave -noupdate -label last_data_received -radix hexadecimal /testbench/last_data_received
add wave -noupdate -label command_valid /testbench/command_valid
add wave -noupdate -label command_type -radix unsigned /testbench/command_type
add wave -noupdate -label bet_amount -radix decimal /testbench/bet_amount
add wave -noupdate -label selected_number -radix decimal /testbench/selected_number
add wave -noupdate -label player_name -radix ascii /testbench/player_name
add wave -noupdate -label state -radix unsigned /testbench/U1/state
add wave -noupdate -label next_state -radix unsigned /testbench/U1/next_state
add wave -noupdate -label pending_command -radix hexadecimal /testbench/U1/pending_command
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 226
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {632127 ps}
