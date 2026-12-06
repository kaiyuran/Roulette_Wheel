# FPGA Roulette Wheel

A roulette game written in Verilog for the DE1-SoC. Players enter bets using a PS/2 keyboard and watch the wheel, game information, and results on a VGA display. The design combines keyboard input, a pseudorandom number generator, and a VGA graphics system.

See the [pics](pics/) folder for pictures of the project.

## What you need

- DE1-SoC board
- PS/2 keyboard and VGA monitor
- Intel Quartus Prime 18.1
- ModelSim Intel FPGA Edition for the supplied simulations

## Build and program

1. Open `Quartus/roulette_main.qpf` in Quartus Prime 18.1.
2. Compile the project using **Processing > Start Compilation**. Keep the repository directory structure intact so the source files and MIF graphics are found. (Optionally, you can use the provided output.sof file in `Quartus/output-files/` to program the board without compiling.)
3. Connect the board and open **Tools > Programmer**. Choose the board and select the SOF file and start programming.
4. Connect the keyboard and VGA monitor. Press **KEY0** to reset the game.

## How to play

The player starts with a balance of 1,000 and the default name `JOHN`. Enter commands on the keyboard, pressing Enter after each field:

| Command | Input sequence | Action |
| --- | --- | --- |
| Red | `R`, Enter, amount, Enter | Bet on red |
| Black | `B`, Enter, amount, Enter | Bet on black |
| Number | `N`, Enter, number, Enter, amount, Enter | Bet on a number from 1 to 36 |
| Name | `P`, Enter, four letters, Enter | Set the player name and seed the random generator |

Backspace removes the last character or digit while entering values. Bets must be greater than zero and at most the current balance. The wager is deducted when the spin starts. A winning red or black bet returns twice the wager; a winning number bet adds 31 times the wager to the remaining balance. Zero is green and loses all supported bets.

The game ends in a loss when the balance reaches zero, or a win when it exceeds 200,000. Press KEY0 to start over.

## Design

- `roulette_main.v` connects the keyboard, game logic, random generator, and display.
- `roulette_game_fsm.v` validates bets, controls spins, updates the balance, and determines the game result.
- `keyboard/` receives PS/2 scan codes and converts keyboard input into commands.
- `rng/` contains the 32-bit LFSR used to generate wheel results.
- `vga/` contains the display, animation, text, and VGA controller modules.

## Simulation

In ModelSim, change the working directory to the relevant testbench folder and run its script:

```tcl
cd Modelsim/ModelSim_Game_FSM
do Game_FSM.tcl
```
