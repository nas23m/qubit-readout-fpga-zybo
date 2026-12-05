# usage: make MODULE=test_rabi   (needs GHDL with LLVM/GCC backend + cocotb 1.9.x)
SIM ?= ghdl
TOPLEVEL_LANG = vhdl
TOPLEVEL = top
MODULE ?= test_rabi
ROOT := $(abspath ../..)
VHDL_SOURCES = $(addprefix $(ROOT)/,$(shell cat $(ROOT)/scripts/files.txt))
EXTRA_ARGS += --std=08 -frelaxed
include $(shell cocotb-config --makefiles)/Makefile.sim
