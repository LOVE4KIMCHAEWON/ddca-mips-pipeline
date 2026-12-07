#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build sim

if command -v iverilog >/dev/null && command -v vvp >/dev/null; then
    simulator=iverilog
elif command -v verilator >/dev/null; then
    simulator=verilator
elif command -v verilator-cli >/dev/null; then
    simulator=verilator-cli
else
    echo "Install Icarus Verilog (iverilog and vvp) or Verilator 5 with a C++ toolchain." >&2
    exit 1
fi

for test in decode data branch reset; do
    bench="tb_$test"
    if [ "$simulator" = iverilog ]; then
        iverilog -g2012 -s "$bench" -o "build/$bench.vvp" "tb/$bench.sv" rtl/*.sv
        vvp "build/$bench.vvp"
    else
        "$simulator" --binary --timing --trace --timescale 1ns/1ps \
            --top-module "$bench" --Mdir "build/$bench" "tb/$bench.sv" rtl/*.sv
        "build/$bench/V$bench"
    fi
done
