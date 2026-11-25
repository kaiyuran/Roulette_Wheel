file copy -force ../roulette_320_9.mif .

vlib work
vlog +incdir+.. ../helpers.v ../object_mem.v ../vga_demo.v testbench.v

vsim -L altera_mf_ver tb_vga_demo

add wave CLOCK_50 KEY plot
add wave -unsigned VGA_X VGA_Y
add wave -unsigned DUT/draw_state DUT/ani_state
add wave -unsigned DUT/bx DUT/by DUT/inside
add wave -unsigned DUT/angle DUT/spin_count DUT/speed_adj
add wave -decimal DUT/s DUT/c DUT/shift_x DUT/shift_y

run -all