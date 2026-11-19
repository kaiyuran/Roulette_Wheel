file copy -force ../MIF/roulette_320_9.mif .

vlib work
vlog ../display.v ../object_mem.v ../vga_address_translator.v testbench.v

vsim -L altera_mf_ver tb_ball_draw

add wave CLOCK_50 Resetn plot
add wave -unsigned VGA_X VGA_Y
add wave -binary VGA_COLOR
add wave -unsigned TEST/state TEST/x_add TEST/y_add TEST/bx TEST/by TEST/d2
add wave TEST/inside

run -all