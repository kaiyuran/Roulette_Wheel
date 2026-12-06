onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLOCK_50 /testbench/CLOCK_50
add wave -noupdate -label reset /testbench/reset
add wave -noupdate -label command_valid /testbench/command_valid
add wave -noupdate -label command_type -radix unsigned /testbench/command_type
add wave -noupdate -label bet_amount -radix unsigned /testbench/bet_amount
add wave -noupdate -label selected_number -radix unsigned /testbench/selected_number
add wave -noupdate -label player_name -radix ascii /testbench/player_name
add wave -noupdate -label load_name /testbench/load_name
add wave -noupdate -label saved_name -radix ascii /testbench/saved_name
add wave -noupdate -label random_num -radix unsigned /testbench/random_num
add wave -noupdate -label rand37 -radix unsigned /testbench/U1/rand37
add wave -noupdate -label winning_number -radix unsigned /testbench/winning_number
add wave -noupdate -label spinning /testbench/spinning
add wave -noupdate -label spin_done /testbench/spin_done
add wave -noupdate -label state -radix unsigned /testbench/U1/state
add wave -noupdate -label next_state -radix unsigned /testbench/U1/next_state
add wave -noupdate -label is_bet_command /testbench/U1/is_bet_command
add wave -noupdate -label valid_bet /testbench/U1/valid_bet
add wave -noupdate -label bet_type -radix unsigned /testbench/bet_type
add wave -noupdate -label bet_number -radix unsigned /testbench/bet_number
add wave -noupdate -label wager -radix unsigned /testbench/wager
add wave -noupdate -label balance -radix unsigned /testbench/balance
add wave -noupdate -label isRed /testbench/U1/isRed
add wave -noupdate -label win /testbench/U1/win
add wave -noupdate -label player_won /testbench/player_won
add wave -noupdate -label gameWinState -radix unsigned /testbench/gameWinState
add wave -noupdate -label result_valid /testbench/result_valid
add wave -noupdate -label invalid_bet /testbench/invalid_bet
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
