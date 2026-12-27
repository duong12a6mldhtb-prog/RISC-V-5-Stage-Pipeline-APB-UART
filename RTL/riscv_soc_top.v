// ============================================================
// riscv_soc_top : He thong RISC-V pipeline 5 tang + APB_Bridge + UART
//  Ban do dia chi:
//    0x0000_0000 - 0x0000_03FF : Data Memory (256 word)
//    0x4000_0000 - 0x4000_0FFF : UART (APB slave)
// ============================================================
module riscv_soc_top (
    input  clk,
    input  rst_n,
    output uart_tx,
    input  uart_rx,
    input  cts_n,
    output rts_n
);
    // ---------------- tin hieu lop CPU ---------------------
    wire [31:0] PCF, instr;
    wire [31:0] ALUResultM, WriteDataM, ReadData;
    wire        MemWriteM, MemReadM, BusStall;
    wire [2:0]  funct3M;
    wire [31:0] dmem_rdata;

    // ---------------- giai ma dia chi o tang MEM -----------
    wire is_uart      = (ALUResultM[31:12] == 20'h40000);
    wire periph_req   = is_uart & (MemWriteM | MemReadM);

    // ---------------- tin hieu giao dien mem_* -------------
    wire        mem_ready;
    wire [31:0] mem_rdata;
    reg  [3:0]  mem_wstrb;
    reg  [31:0] mem_wdata;

    // byte strobe + can chinh du lieu ghi theo funct3 (sb/sh/sw)
    always @(*) begin
        mem_wstrb = 4'b0000;
        mem_wdata = WriteDataM;
        if (MemWriteM) begin
            case (funct3M)
                3'b000: begin mem_wstrb = 4'b0001 << ALUResultM[1:0];
                              mem_wdata = {4{WriteDataM[7:0]}};  end   // sb
                3'b001: begin mem_wstrb = ALUResultM[1] ? 4'b1100 : 4'b0011;
                              mem_wdata = {2{WriteDataM[15:0]}}; end   // sh
                default:      mem_wstrb = 4'b1111;                      // sw
            endcase
        end
    end

    // cat byte/half va mo rong dau cho du lieu doc tu UART (lb, lh, lbu, lhu)
    wire [7:0]  ur_byte = mem_rdata >> {ALUResultM[1:0], 3'b000};   // byte o vi tri addr[1:0]
    wire [15:0] ur_half = ALUResultM[1] ? mem_rdata[31:16] : mem_rdata[15:0];
    reg  [31:0] uart_rdata;
    always @(*) begin
        case (funct3M)
            3'b000:  uart_rdata = {{24{ur_byte[7]}},  ur_byte};    // lb
            3'b001:  uart_rdata = {{16{ur_half[15]}}, ur_half};    // lh
            3'b100:  uart_rdata = {24'b0, ur_byte};                // lbu
            3'b101:  uart_rdata = {16'b0, ur_half};                // lhu
            default: uart_rdata = mem_rdata;                        // lw
        endcase
    end

    // dung toan bo pipeline cho den khi APB tra ve mem_ready
    assign BusStall = periph_req & ~mem_ready;
    assign ReadData = is_uart ? uart_rdata : dmem_rdata;

    // ---------------- APB bus ------------------------------
    wire        PSEL, PENABLE, PWRITE, PREADY, PSLVERR;
    wire [31:0] PADDR, PWDATA, PRDATA;
    wire [3:0]  PSTRB;

    riscv_core core_top (
        .clk(clk), .rst_n(rst_n),
        .instr(instr), .ReadData(ReadData), .BusStall(BusStall),
        .PCF(PCF), .MemWriteM(MemWriteM),
        .ALUResultM(ALUResultM), .WriteDataM(WriteDataM),
        .funct3M(funct3M), .MemReadM(MemReadM));

    Instruction_Memory Instr_Memory (.A(PCF), .instr(instr));

    Data_Memory Data_Memory_i (
        .clk(clk), .rst_n(rst_n),
        .MemWriteM(MemWriteM & ~is_uart),        // khong ghi DMEM khi truy cap UART
        .ALUResultM(ALUResultM), .WriteDataM(WriteDataM),
        .funct3M(funct3M), .ReadData(dmem_rdata));

    apb_bridge u_bridge (
        .PCLK(clk), .PRESETn(rst_n),
        .mem_valid(periph_req), .mem_instr(1'b0),
        .mem_addr(ALUResultM), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_ready(mem_ready), .mem_rdata(mem_rdata),
        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR));

    apb_uart u_uart (
        .PCLK(clk), .PRESETn(rst_n),
        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR),
        .uart_tx(uart_tx), .uart_rx(uart_rx),
        .cts_n(cts_n), .rts_n(rts_n));

endmodule
