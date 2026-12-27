module Instruction_Memory #(
    parameter MEM_FILE = "program.hex"   // file ma may (hex, moi dong 1 lenh); "" = khong nap
)(
    input      [31:0] A,
    output     [31:0] instr
);
    reg [31:0] instructions_Value [0:255];  //maximum 256 instruction

    // Nap chuong trinh luc khoi dong (mo phong va FPGA deu ho tro)
    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1)
            instructions_Value[i] = 32'h0000_0013;          // lap day bang nop (addi x0,x0,0)
        if (MEM_FILE != "")
            $readmemh(MEM_FILE, instructions_Value);     // ghi de phan dau bang chuong trinh
    end

    assign instr = instructions_Value[A[9:2]];         // 256 o -> chi can 8 bit dia chi

endmodule
