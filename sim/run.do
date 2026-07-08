# 1. Close active sims and clear terminal
quit -sim
clear

# 2. Nuke old artifacts and create fresh library
if [file exists work] {
    vdel -all
}
vlib work
vmap work work

# 3. Compile everything together as one unit
# (Adjust the path on line 16 if your testbench file has a different name)
vlog -sv -work work \
    ../rtl/ahb2wb_bridge.sv \
    ../rtl/wb_dummy_slave.sv \
    ../tb/tb_ahb2wb.sv

# 4. Load Simulation
vsim -voptargs="+acc" work.tb_ahb2wb

# 5. Add essential signals to the waveform
add wave -position insertpoint sim:/tb_ahb2wb/*
add wave -position insertpoint sim:/tb_ahb2wb/dut/*

# 6. Run the testbench to completion
run -all