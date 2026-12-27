# ============================================================
# chay.do : bien dich va mo phong. Go trong o Transcript cua QuestaSim:
#   cd E:/DATN/TB_gon
#   do chay.do             chay ca 4 bai
#   do chay.do t_uart      chay 1 bai: t_isa, t1, t_uart hoac t_txdone
# ============================================================
set bai all
if {[info exists argc] && $argc > 0} { set bai $1 }
quit -sim
if {![file isdirectory work]} { vlib work }
# RTL khong co `timescale nen dat mac dinh 1ns/1ps; +acc giu tin hieu ben trong de xem song
eval vlog -quiet -work work -timescale 1ns/1ps +acc [glob ../RTL/*.v] tb.v
vsim -quiet -voptargs=+acc -onfinish stop work.tb +bai=$bai

if {![batch_mode]} {
  view wave
  delete wave *
  set D /tb/dut; set C $D/core_top; set U $D/u_uart
  add wave -radix ascii -label "bai test" /tb/ten_bai
  add wave /tb/clk /tb/rst_n
  add wave -radix unsigned /tb/cyc
  add wave -expand -group CPU -radix hex $D/PCF $C/instrD $D/ALUResultM $D/WriteDataM $D/ReadData $D/MemWriteM $D/MemReadM
  add wave -expand -group Hazard $C/ForwardAE $C/ForwardBE $C/StallF $C/StallD $C/FlushD $C/FlushE $C/PCSrcE $D/BusStall
  add wave -expand -group APB -radix hex $D/u_bridge/state $D/PSEL $D/PENABLE $D/PWRITE $D/PREADY $D/PSLVERR $D/PADDR $D/PWDATA $D/PSTRB $D/PRDATA
  add wave -expand -group UART -radix hex $D/uart_tx $U/start_tx $U/tx_data $U/tx_busy $U/tx_done $U/u_uart_tx/state $U/u_uart_rx/state $U/rx_done $U/rx_data $U/parity_error $U/u_regfile/cfg_reg $U/u_regfile/baud_div_reg
  add wave -group "Thanh ghi" -radix hex $C/datapath_i/RF/Registers
  configure wave -namecolwidth 200 -valuecolwidth 90 -timelineunits ns -signalnamewidth 1
}
run -all
if {![batch_mode]} { wave zoom full }
