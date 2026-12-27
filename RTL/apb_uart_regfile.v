// ============================================================
// apb_uart_regfile : APB Slave + tap thanh ghi cua UART
//  0x00 tx_data_reg  RW  [7:0]  (khong ghi duoc khi tx_busy=1)
//  0x04 rx_data_reg  RO  [7:0]
//  0x08 cfg_reg      RW  [4:0]  {parity_type,parity_en,stop_bit_num,data_bit_num}
//  0x0C ctrl_reg     RW  [0]    start_tx, tu xoa khi tx_busy len 1
//  0x10 stt_reg      RO  [3:0]  {bus_err,parity_error,rx_done,tx_done}
//                     doc stt_reg xoa co bus_err
//  0x14 baud_div_reg RW  [15:0] reset = 16
// ============================================================
module apb_uart_regfile (
    input             PCLK,
    input             PRESETn,
    // APB slave interface
    input             PSEL,
    input             PENABLE,
    input             PWRITE,
    input      [31:0] PADDR,
    input      [31:0] PWDATA,
    input      [3:0]  PSTRB,
    output reg [31:0] PRDATA,
    output            PREADY,
    output            PSLVERR,
    // toi UART_TX / UART_RX / baud_gen
    output     [7:0]  tx_data,
    output     [1:0]  data_bit_num,
    output            stop_bit_num,
    output            parity_en,
    output            parity_type,
    output            start_tx,
    output     [15:0] baud_div,
    // trang thai tu UART_TX / UART_RX
    input             tx_busy,
    input             tx_done,
    input      [7:0]  rx_data,
    input             rx_done,
    input             parity_error
);
    localparam A_TX   = 3'd0, A_RX  = 3'd1, A_CFG  = 3'd2,
               A_CTRL = 3'd3, A_STT = 3'd4, A_BAUD = 3'd5;

    reg [7:0]  tx_data_reg;
    reg [7:0]  rx_data_reg;
    reg [4:0]  cfg_reg;
    reg        ctrl_reg;
    reg [15:0] baud_div_reg;
    reg        rx_done_flag, perr_flag;
    reg        bus_err_flag;                       // co loi APB (dinh)

    wire [2:0] addr      = PADDR[4:2];
    wire       access    = PSEL & PENABLE;          // pha ACCESS
    wire       wr_en     = access &  PWRITE;
    wire       rd_en     = access & ~PWRITE;
    wire       addr_err  = (addr > A_BAUD) | (|PADDR[11:5]);   // ngoai 0x00-0x14: khong cho trung lap
    wire       ro_err    = PWRITE & ((addr == A_RX) | (addr == A_STT));
    wire       busy_err  = PWRITE & (addr == A_TX) & tx_busy;

    assign PREADY  = 1'b1;                               // khong co wait state
    assign PSLVERR = access & (addr_err | ro_err | busy_err);

    // byte-strobe helper
    function [31:0] strb_merge(input [31:0] old_v, input [31:0] new_v, input [3:0] strb);
        strb_merge = { strb[3] ? new_v[31:24] : old_v[31:24],
                       strb[2] ? new_v[23:16] : old_v[23:16],
                       strb[1] ? new_v[15:8]  : old_v[15:8],
                       strb[0] ? new_v[7:0]   : old_v[7:0] };
    endfunction

    // ---------------- ghi thanh ghi ------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            tx_data_reg  <= 8'h00;
            cfg_reg      <= 5'h00;
            ctrl_reg     <= 1'b0;
            baud_div_reg <= 16'h0010;
        end
        else begin
            if (tx_busy) ctrl_reg <= 1'b0;               // tu xoa start_tx
            if (wr_en && !PSLVERR) begin
                case (addr)
                    A_TX  : tx_data_reg  <= strb_merge({24'b0, tx_data_reg},  PWDATA, PSTRB);
                    A_CFG : cfg_reg      <= strb_merge({27'b0, cfg_reg},      PWDATA, PSTRB);
                    A_CTRL: if (PSTRB[0]) ctrl_reg <= PWDATA[0];
                    A_BAUD: baud_div_reg <= strb_merge({16'b0, baud_div_reg}, PWDATA, PSTRB);
                    default: ;
                endcase
            end
        end
    end

    // ---------------- latch du lieu nhan + co trang thai ---
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_data_reg  <= 8'h00;
            rx_done_flag <= 1'b0;
            perr_flag    <= 1'b0;
            bus_err_flag <= 1'b0;
        end
        else begin
            // co loi bus: bat khi co giao dich loi, xoa khi CPU doc stt_reg
            if (PSLVERR)                                 bus_err_flag <= 1'b1;
            else if (rd_en && !addr_err && addr == A_STT) bus_err_flag <= 1'b0;

            if (rx_done) begin
                rx_data_reg  <= rx_data;
                rx_done_flag <= 1'b1;
                perr_flag    <= parity_error;
            end
            else if (rd_en && !addr_err && addr == A_RX) begin      // doc rx_data -> xoa co
                rx_done_flag <= 1'b0;
                perr_flag    <= 1'b0;
            end
        end
    end

    // ---------------- doc thanh ghi (to hop) ---------------
    always @(*) begin
        if (addr_err) PRDATA = 32'h0;                    // dia chi khong hop le doc ra 0
        else case (addr)
            A_TX   : PRDATA = {24'b0, tx_data_reg};
            A_RX   : PRDATA = {24'b0, rx_data_reg};
            A_CFG  : PRDATA = {27'b0, cfg_reg};
            A_CTRL : PRDATA = {31'b0, ctrl_reg};
            A_STT  : PRDATA = {28'b0, bus_err_flag, perr_flag, rx_done_flag, tx_done & ~ctrl_reg}; // chua bat dau phat thi chua 'done'
            A_BAUD : PRDATA = {16'b0, baud_div_reg};
            default: PRDATA = 32'h0;
        endcase
    end

    assign tx_data      = tx_data_reg;
    assign data_bit_num = cfg_reg[1:0];
    assign stop_bit_num = cfg_reg[2];
    assign parity_en    = cfg_reg[3];
    assign parity_type  = cfg_reg[4];
    assign start_tx     = ctrl_reg;
    assign baud_div     = baud_div_reg;

endmodule
