TOP_MODULE = tb
SRCS       = testbench.sv single_cycle.sv
VCD_FILE = tb.vcd

.PHONY: all sim wave clean

all: sim

sim:
	verilator --binary --trace -j 0 --top $(TOP_MODULE) $(SRCS)
	./obj_dir/V$(TOP_MODULE)

wave: sim
	gtkwave $(VCD_FILE) &

clean:
	rm -rf obj_dir $(VCD_FILE)


