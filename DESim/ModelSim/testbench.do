file copy -force ../roulette_320_9.mif .

vlib work
vlog +incdir+.. ../object_mem.v ../vga_demo.v testbench.v

vsim -L altera_mf_ver tb_vga_demo

add wave CLOCK_50 KEY plot
add wave -unsigned VGA_X VGA_Y
add wave -hex VGA_COLOR DUT/address DUT/MIF_color

run -all
