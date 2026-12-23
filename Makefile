SIM = icarus
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(PWD)/pe.sv $(PWD)/systolic.sv
COCOTB_TOPLEVEL = systolic
COCOTB_TEST_MODULES = systolic_tests
WAVES = 1
include $(shell cocotb-config --makefiles)/Makefile.sim
