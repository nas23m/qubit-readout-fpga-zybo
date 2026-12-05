.PHONY: sim cocotb sw-test build deploy clean
sim:      ; scripts/sim.sh
cocotb:   ; $(MAKE) -C sim/cocotb MODULE=test_rabi && $(MAKE) -C sim/cocotb MODULE=test_t1 && $(MAKE) -C sim/cocotb MODULE=test_readout && $(MAKE) -C sim/cocotb MODULE=test_active_reset
sw-test:  ; python3 -m pytest sw/tests -q
build:    ; vivado -mode batch -source vivado/build.tcl
deploy:   ; scripts/deploy.sh $(BOARD)
clean:    ; rm -rf build sim/cocotb/sim_build* sim/cocotb/results*.xml sim/cocotb/__pycache__
