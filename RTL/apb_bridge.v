// ============================================================
// apb_bridge : APB Master - chuyen yeu cau truy cap bo nho cua
//              CPU (mem_*) sang giao dich APB (SETUP -> ACCESS)
// ============================================================
module apb_bridge (
    input             PCLK,
    input             PRESETn,
    // giao dien phia CPU
    input             mem_valid,
    input             mem_instr,      // =1 neu la nap lenh (khong dung cho UART)
    input      [31:0] mem_addr,
    input      [31:0] mem_wdata,
    input      [3:0]  mem_wstrb,      // =0000 -> doc, khac 0 -> ghi
    output            mem_ready,
    output     [31:0] mem_rdata,
    // giao dien APB master
    output reg        PSEL,
    output reg        PENABLE,
    output reg        PWRITE,
    output reg [31:0] PADDR,
    output reg [31:0] PWDATA,
    output reg [3:0]  PSTRB,
    input      [31:0] PRDATA,
    input             PREADY,
    input             PSLVERR
);
    localparam IDLE = 2'd0, SETUP = 2'd1, ACCESS = 2'd2;
    reg [1:0] state;

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            state   <= IDLE;
            PSEL    <= 1'b0;
            PENABLE <= 1'b0;
            PWRITE  <= 1'b0;
            PADDR   <= 32'd0;
            PWDATA  <= 32'd0;
            PSTRB   <= 4'd0;
        end
        else begin
            case (state)
                IDLE: if (mem_valid && !mem_instr) begin
                    PADDR   <= mem_addr;            // latch dia chi / du lieu
                    PWDATA  <= mem_wdata;
                    PWRITE  <= |mem_wstrb;
                    PSTRB   <= mem_wstrb;
                    PSEL    <= 1'b1;
                    PENABLE <= 1'b0;
                    state   <= SETUP;
                end
                SETUP: begin                         // chuyen vo dieu kien
                    PENABLE <= 1'b1;
                    state   <= ACCESS;
                end
                ACCESS: if (PREADY) begin            // giao dich hoan tat
                    PSEL    <= 1'b0;
                    PENABLE <= 1'b0;
                    state   <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end

    // phan hoi ve CPU trong chinh chu ky ACCESS co PREADY=1
    assign mem_ready = (state == ACCESS) & PREADY;
    assign mem_rdata = PRDATA;

endmodule
