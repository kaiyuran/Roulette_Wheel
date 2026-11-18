# stop any simulation that is currently running
quit -sim

# create the default "work" library
vlib work;

# compile helper modules
vlog ../Key_To_ASCII.v
vlog ../Key_To_Digit.v

# compile the Verilog source code in the parent folder
vlog ../Keyboard_FSM.v
# compile the Verilog code of the testbench
vlog Keyboard_FSM_testbench.v
# start the Simulator, including some libraries that may be needed
vsim work.testbench -Lf 220model -Lf altera_mf_ver -Lf verilog
# show waveforms specified in wave.do
do wave.do
# advance the simulation the desired amount of time
run -all
