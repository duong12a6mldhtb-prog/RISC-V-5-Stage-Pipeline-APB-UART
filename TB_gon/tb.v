`timescale 1ns/1ps
// ============================================================
// tb.v : testbench muc he thong cho riscv_soc_top
//  - uart_tx noi vong ve uart_rx, cts_n = 0
//  - chay lan luot cac bai trong bai_test.vh, truoc moi bai deu reset lai chip
//  - tu so ket qua voi gia tri ky vong, in PASS / FAIL va bang tong hop
//  +bai=<ten>  chi chay 1 bai, vi du +bai=t_uart
//  +trace      in chuyen tiep, stall, flush, BusStall tung chu ky
// ============================================================
module tb;
  reg clk = 0, rst_n = 0;
  wire tx, rts_n;
  always #5 clk = ~clk;

  riscv_soc_top dut(.clk(clk), .rst_n(rst_n), .uart_tx(tx), .uart_rx(tx), .cts_n(1'b0), .rts_n(rts_n));
  defparam dut.Instr_Memory.MEM_FILE = "";      // chuong trinh do testbench nap

  reg [8*16-1:0] ten_bai, chon;                 // ten bai dang chay, bai duoc chon
  reg [31:0] nhan;
  integer cyc = 0, maxc = 0, n_stall = 0, n_rx = 0;
  integer i, b, pc, nchk, nerr, n_pass = 0, n_chay = 0;

  `include "bai_test.vh"

  // ---------- chay cac bai ----------
  initial begin
    if (!$value$plusargs("bai=%s", chon)) chon = "all";
    #1;                                         // cho khoi initial cua bo nho lenh chay xong
    for (b = 0; b < SO_BAI; b = b + 1) begin
      rst_n = 0; pc = 0;
      for (i = 0; i < 256; i = i + 1) begin
        dut.Instr_Memory.instructions_Value[i] = 32'h00000013;   // nop
        dut.Data_Memory_i.Data_Mem[i] = 0;
      end
      for (i = 0; i < 32; i = i + 1) dut.core_top.datapath_i.RF.Registers[i] = 0;
      nap_bai(b);
      if (chon == "all" || chon == ten_bai) begin
        cyc = 0; n_stall = 0; n_rx = 0; nchk = 0; nerr = 0;
        $display("---------- %0s ----------", ten_bai);
        repeat (2) @(posedge clk);
        @(negedge clk) rst_n = 1;               // tha reset giua chu ky
        wait (cyc == maxc);
        in_ket_qua;
        kiem_tra_bai(b);
        n_chay = n_chay + 1;
        if (nerr == 0 && nchk > 0) begin n_pass = n_pass + 1; $display("*** PASS: %0s (%0d muc kiem tra) ***", ten_bai, nchk); end
        else $display("*** FAIL: %0s (%0d/%0d muc sai) ***", ten_bai, nerr, nchk);
        @(negedge clk);
      end
    end
    if (n_chay == 0) $display("*** FAIL: khong co bai ten %0s ***", chon);
    else $display("========== TONG HOP: %0d/%0d bai PASS ==========", n_pass, n_chay);
    $finish;
  end

  // ---------- dem chu ky va theo doi APB, UART ----------
  always @(posedge clk) if (rst_n) begin
    if (dut.u_uart.u_uart_rx.rx_done)
      $display("[%0d] UART nhan duoc byte %h", cyc, dut.u_uart.u_uart_rx.rx_data);
    if (dut.u_uart.u_uart_tx.state == 0 && dut.u_uart.u_uart_tx.next_state == 1)
      $display("[%0d] TX bat dau phat byte %h", cyc, dut.u_uart.tx_data);
    if (dut.u_bridge.state == 2 && dut.u_bridge.PWRITE)
      $display("[%0d] APB ghi addr=%h data=%h", cyc, dut.u_bridge.PADDR, dut.u_bridge.PWDATA);
    if ($test$plusargs("trace"))
      $display("c%0d PCF=%h instrD=%h FA=%b FB=%b stF=%b flE=%b PCSrcE=%b Bus=%b", cyc + 1, dut.PCF, dut.core_top.instrD,
        dut.core_top.ForwardAE, dut.core_top.ForwardBE, dut.core_top.StallF, dut.core_top.FlushE, dut.core_top.PCSrcE, dut.BusStall);
    if (dut.core_top.StallF && !dut.BusStall) n_stall = n_stall + 1;
    if (dut.u_uart.u_uart_rx.rx_done)         n_rx    = n_rx + 1;
    cyc = cyc + 1;
  end

  // ---------- cac task dung chung ----------
  task L(input [31:0] ma_may); begin
    dut.Instr_Memory.instructions_Value[pc] = ma_may; pc = pc + 1;
  end endtask

  task so_sanh(input [31:0] co, input [31:0] can); begin
    nchk = nchk + 1;
    if (co !== can) begin nerr = nerr + 1; $display("  SAI o muc %0d: co %h, mong doi %h", nchk, co, can); end
  end endtask

  task KT_X(input integer n, input [31:0] can); begin
    nhan = dut.core_top.datapath_i.RF.Registers[n];
    if (nhan !== can) $display("  thanh ghi x%0d sai:", n);
    so_sanh(nhan, can);
  end endtask

  task KT_STALL(input integer can); so_sanh(n_stall, can); endtask
  task KT_RX(input integer can);    so_sanh(n_rx, can);    endtask

  task in_ket_qua; begin
    for (i = 1; i < 32; i = i + 1)
      if (dut.core_top.datapath_i.RF.Registers[i] !== 0) $display("x%0d = %h", i, dut.core_top.datapath_i.RF.Registers[i]);
    $display("mem[0]=%h  so chu ky stall=%0d  so byte UART nhan=%0d", dut.Data_Memory_i.Data_Mem[0], n_stall, n_rx);
  end endtask
endmodule
