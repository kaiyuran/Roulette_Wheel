quit -sim
file delete -force MIF
file copy ../MIF MIF

vlib work
vlog ../display.v ../ball_draw.v ../text_draw.v ../bin32_to_ascii8.v ../helpers.v ../object_mem.v ../vga_address_translator.v ../vga_adapter.v ../vga_controller.v ../vga_pll.v testbench.v
vsim -L altera_mf_ver testbench

add wave CLOCK_50 KEY spinning spin_done
add wave DUT/ball_idle DUT/b_write
add wave DUT/tbusy DUT/t_write
add wave DUT/spin_pending DUT/spin_go DUT/spin_running

run -all
