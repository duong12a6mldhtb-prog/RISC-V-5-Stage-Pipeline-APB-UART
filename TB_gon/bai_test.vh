// ============================================================
// bai_test.vh : 4 chuong trinh kiem tra va gia tri ky vong
//   L(ma_may)        nap 1 lenh vao bo nho lenh; ben phai la lenh hop ngu
//   KT_X(n, gia_tri) thanh ghi xn phai bang gia_tri
//   KT_STALL(n)      so chu ky dung do load-use
//   KT_RX(n)         so byte UART nhan duoc
// Muon them bai: them 1 nhanh vao ca hai task ben duoi, tang SO_BAI.
// ============================================================
localparam SO_BAI = 4;

task nap_bai(input integer b); begin
  case (b)
  0: begin // ---------- t_isa : du 37 lenh RV32I, moi lenh ghi vao 1 thanh ghi rieng ----------
    ten_bai = "t_isa"; maxc = 120;
    // Toan hang: x1 = -8 (0xFFFFFFF8), x2 = 3
    L(32'hff800093); // addi x1, x0, -8            # [I] addi  x1 = 0xFFFFFFF8
    L(32'h00300113); // addi x2, x0, 3             #           x2 = 3
    // ---- R-type (10 lenh) ----
    L(32'h002081b3); // add  x3,  x1, x2           # -8 + 3        = 0xFFFFFFFB
    L(32'h40208233); // sub  x4,  x1, x2           # -8 - 3        = 0xFFFFFFF5
    L(32'h002112b3); // sll  x5,  x2, x2           # 3 << 3        = 0x18
    L(32'h0020a333); // slt  x6,  x1, x2           # -8 < 3 (dau)  = 1
    L(32'h0020b3b3); // sltu x7,  x1, x2           # FFFFFFF8 < 3  = 0
    L(32'h0020c433); // xor  x8,  x1, x2           #               = 0xFFFFFFFB
    L(32'h0020d4b3); // srl  x9,  x1, x2           # >> 3 logic    = 0x1FFFFFFF
    L(32'h4020d533); // sra  x10, x1, x2           # >> 3 so hoc   = 0xFFFFFFFF
    L(32'h0020e5b3); // or   x11, x1, x2           #               = 0xFFFFFFFB
    L(32'h0020f633); // and  x12, x1, x2           #               = 0
    // ---- I-type (9 lenh, tinh ca addi o tren la 10) ----
    L(32'hff90a693); // slti  x13, x1, -7          # -8 < -7       = 1
    L(32'hfff13713); // sltiu x14, x2, -1          # 3 < FFFFFFFF  = 1
    L(32'h7ff14793); // xori  x15, x2, 0x7FF       #               = 0x7FC
    L(32'h10016813); // ori   x16, x2, 0x100       #               = 0x103
    L(32'h0f00f893); // andi  x17, x1, 0xF0        #               = 0xF0
    L(32'h00411913); // slli  x18, x2, 4           #               = 0x30
    L(32'h01c0d993); // srli  x19, x1, 28          #               = 0xF
    L(32'h4010da13); // srai  x20, x1, 1           #               = 0xFFFFFFFC
    // ---- U-type (2 lenh) ----
    L(32'h12345ab7); // lui   x21, 0x12345         #               = 0x12345000
    L(32'h00001b17); // auipc x22, 1               # PC + 0x1000   (PC = 0x54) = 0x1054
    // ---- Luu (3 lenh) ----
    L(32'h87654bb7); // lui  x23, 0x87654
    L(32'h321b8b93); // addi x23, x23, 0x321       # x23 = 0x87654321
    L(32'h01702023); // sw   x23, 0(x0)            # mem[0..3] = 87654321
    L(32'h00101223); // sh   x1,  4(x0)            # mem[4..5] = FFF8
    L(32'h00100323); // sb   x1,  6(x0)            # mem[6]    = F8
    // ---- Nap (5 lenh) ----
    L(32'h00002c03); // lw   x24, 0(x0)            #               = 0x87654321
    L(32'h00401c83); // lh   x25, 4(x0)            # FFF8 mo rong dau  = 0xFFFFFFF8
    L(32'h00405d03); // lhu  x26, 4(x0)            # FFF8 dien 0       = 0x0000FFF8
    L(32'h00600d83); // lb   x27, 6(x0)            # F8 mo rong dau    = 0xFFFFFFF8
    L(32'h00604e03); // lbu  x28, 6(x0)            # F8 dien 0         = 0x000000F8
    // ---- Re nhanh (6 lenh) : x30 = co ket qua ----
    // moi lenh thu 2 lan: lan 1 PHAI nhay (bo qua lenh bao loi 0x400),
    // lan 2 KHONG duoc nhay (thuc hien lenh bat bit tuong ung)
    L(32'h00210463); // beq  x2, x2, b1
    L(32'h400f6f13); // ori  x30, x30, 0x400
    // b1:
    L(32'h00208463); // beq  x1, x2, b2
    L(32'h001f6f13); // ori  x30, x30, 1
    // b2:
    L(32'h00209463); // bne  x1, x2, b3
    L(32'h400f6f13); // ori  x30, x30, 0x400
    // b3:
    L(32'h00211463); // bne  x2, x2, b4
    L(32'h002f6f13); // ori  x30, x30, 2
    // b4:
    L(32'h0020c463); // blt  x1, x2, b5
    L(32'h400f6f13); // ori  x30, x30, 0x400
    // b5:
    L(32'h00114463); // blt  x2, x1, b6
    L(32'h004f6f13); // ori  x30, x30, 4
    // b6:
    L(32'h00115463); // bge  x2, x1, b7
    L(32'h400f6f13); // ori  x30, x30, 0x400
    // b7:
    L(32'h0020d463); // bge  x1, x2, b8
    L(32'h008f6f13); // ori  x30, x30, 8
    // b8:
    L(32'h00116463); // bltu x2, x1, b9
    L(32'h400f6f13); // ori  x30, x30, 0x400
    // b9:
    L(32'h0020e463); // bltu x1, x2, b10
    L(32'h010f6f13); // ori  x30, x30, 16
    // b10:
    L(32'h0020f463); // bgeu x1, x2, b11
    L(32'h400f6f13); // ori  x30, x30, 0x400
    // b11:
    L(32'h00117463); // bgeu x2, x1, b12
    L(32'h020f6f13); // ori  x30, x30, 32
    // b12:
    // ---- Nhay (2 lenh) ----
    L(32'h00800fef); // jal  x31, j1               # x31 = dia chi lenh ke tiep
    L(32'h200f6f13); // ori  x30, x30, 0x200       # loi neu jal khong nhay
    // j1:
    L(32'h0f000ee7); // jalr x29, 240(x0)           # nhay tuyet doi toi j2 (0xF0), x29 = dia chi lenh ke tiep
    L(32'h100f6f13); // ori  x30, x30, 0x100       # loi neu jalr khong nhay
    // j2:
    // end:
    L(32'h0000006f); // jal  x0, end
  end
  1: begin // ---------- t1 : pipeline: chuyen tiep, dung load-use, xoa lenh sau re nhanh ----------
    ten_bai = "t1"; maxc = 60;
    L(32'h00500093); // addi x1, x0, 5
    L(32'h00300113); // addi x2, x0, 3
    L(32'h002081b3); // add x3, x1, x2
    L(32'h00302023); // sw x3, 0(x0)
    L(32'h00002203); // lw x4, 0(x0)
    L(32'h00320663); // beq x4, x3, 12
    L(32'h00100293); // addi x5, x0, 1
    L(32'h00200293); // addi x5, x0, 2
    L(32'h00700313); // addi x6, x0, 7
    // end:
    L(32'h0000006f); // jal x0, end
  end
  2: begin // ---------- t_uart : phat 0x41 qua UART noi vong, doc lai qua APB ----------
    ten_bai = "t_uart"; maxc = 800;
    L(32'h40000737); // lui  x14, 0x40000
    L(32'h01000693); // addi x13, x0, 16
    L(32'h00d72a23); // sw   x13, 20(x14)
    L(32'h00300693); // addi x13, x0, 3
    L(32'h00d72423); // sw   x13, 8(x14)
    L(32'h04100693); // addi x13, x0, 0x41
    L(32'h00d72023); // sw   x13, 0(x14)
    L(32'h00100693); // addi x13, x0, 1
    L(32'h00d72623); // sw   x13, 12(x14)
    // wait:
    L(32'h01072783); // lw   x15, 16(x14)
    L(32'h0027f793); // andi x15, x15, 2
    L(32'hfe078ce3); // beq  x15, x0, wait
    L(32'h00472803); // lw   x16, 4(x14)
    L(32'h01072883); // lw   x17, 16(x14)
    // end:
    L(32'h0000006f); // jal  x0, end
  end
  3: begin // ---------- t_txdone : cho tx_done roi phat byte thu hai ----------
    ten_bai = "t_txdone"; maxc = 1500;
    L(32'h40000737); // lui  x14, 0x40000
    L(32'h01000693); // addi x13, x0, 16
    L(32'h00d72a23); // sw   x13, 20(x14)
    L(32'h00300693); // addi x13, x0, 3
    L(32'h00d72423); // sw   x13, 8(x14)
    L(32'h04100693); // addi x13, x0, 0x41
    L(32'h00d72023); // sw   x13, 0(x14)
    L(32'h00100693); // addi x13, x0, 1
    L(32'h00d72623); // sw   x13, 12(x14)
    // w1:
    L(32'h01072783); // lw   x15, 16(x14)
    L(32'h0017f793); // andi x15, x15, 1
    L(32'hfe078ce3); // beq  x15, x0, w1     # cho tx_done = 1 roi moi gui byte 2
    L(32'h04200693); // addi x13, x0, 0x42
    L(32'h00d72023); // sw   x13, 0(x14)     # ghi byte 2
    L(32'h00100693); // addi x13, x0, 1
    L(32'h00d72623); // sw   x13, 12(x14)
    L(32'h00072903); // lw   x18, 0(x14)     # doc lai tx_data_reg
    // end:
    L(32'h0000006f); // jal  x0, end
  end
  endcase
end endtask

task kiem_tra_bai(input integer b); begin
  case (b)
  0: begin // t_isa
    KT_X(1, 32'hfffffff8);
    KT_X(2, 32'h00000003);
    KT_X(3, 32'hfffffffb);
    KT_X(4, 32'hfffffff5);
    KT_X(5, 32'h00000018);
    KT_X(6, 32'h00000001);
    KT_X(7, 32'h00000000);
    KT_X(8, 32'hfffffffb);
    KT_X(9, 32'h1fffffff);
    KT_X(10, 32'hffffffff);
    KT_X(11, 32'hfffffffb);
    KT_X(12, 32'h00000000);
    KT_X(13, 32'h00000001);
    KT_X(14, 32'h00000001);
    KT_X(15, 32'h000007fc);
    KT_X(16, 32'h00000103);
    KT_X(17, 32'h000000f0);
    KT_X(18, 32'h00000030);
    KT_X(19, 32'h0000000f);
    KT_X(20, 32'hfffffffc);
    KT_X(21, 32'h12345000);
    KT_X(22, 32'h00001054);
    KT_X(23, 32'h87654321);
    KT_X(24, 32'h87654321);
    KT_X(25, 32'hfffffff8);
    KT_X(26, 32'h0000fff8);
    KT_X(27, 32'hfffffff8);
    KT_X(28, 32'h000000f8);
    KT_X(29, 32'h000000ec);
    KT_X(30, 32'h0000003f);
    KT_X(31, 32'h000000e4);
  end
  1: begin // t1
    KT_X(1, 32'h00000005);
    KT_X(2, 32'h00000003);
    KT_X(3, 32'h00000008);
    KT_X(4, 32'h00000008);
    KT_X(5, 32'h00000000);
    KT_X(6, 32'h00000007);
    KT_STALL(1);
  end
  2: begin // t_uart
    KT_X(15, 32'h00000002);
    KT_X(16, 32'h00000041);
    KT_X(17, 32'h00000001);
    KT_RX(1);
  end
  3: begin // t_txdone
    KT_X(18, 32'h00000042);
    KT_RX(2);
  end
  endcase
end endtask
