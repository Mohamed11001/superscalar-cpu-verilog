# Needs Icarus Verilog (iverilog, vvp) on the PATH.
IVERILOG ?= iverilog
VVP      ?= vvp
FLAGS    := -g2012 -I rtl -s tb -c rtl.f
RTL      := rtl/isa.vh $(shell cat rtl.f)

.PHONY: all m1 m2a m2b m3 m4 clean
all: m1 m2a m2b m3 m4

m1 m2a m2b m3 m4: %: build/%.vvp
	cd build && $(VVP) $*.vvp | tee $*.log
	@grep -q '^PASS' build/$*.log && ! grep -q '^FAIL' build/$*.log

build/m1.vvp:  tb/tb_m1_scalar.v
build/m2a.vvp: tb/tb_m2_in_order.v
build/m2b.vvp: tb/tb_m2_in_order.v
build/m2b.vvp: PARAMS := -P tb.POLICY=1
build/m3.vvp:  tb/tb_m3_out_of_order.v
build/m4.vvp:  tb/tb_m4_benchmark.v

build/%.vvp: $(RTL) rtl.f
	@mkdir -p build
	$(IVERILOG) $(FLAGS) $(PARAMS) -o $@ $(filter tb/%,$^)

clean:
	rm -rf build
