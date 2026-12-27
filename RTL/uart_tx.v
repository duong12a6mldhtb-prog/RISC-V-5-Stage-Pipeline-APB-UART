// ============================================================
// uart_tx : Khoi phat UART (PISO)
// Frame: [START=0] [D0..D(N-1)] [PARITY?] [STOP1=1] [STOP2=1]?
// FSM : IDLE -> START -> DATA -> (PARITY) -> STOP1 -> (STOP2) -> IDLE
// ============================================================
module uart_tx (
    input            PCLK,
    input            PRESETn,
    input            baud_tick,
    input            start_tx,
    input      [7:0] tx_data,
    input      [1:0] data_bit_num,   // 00=5b 01=6b 10=7b 11=8b
    input            parity_en,
    input            parity_type,    // 0=Odd 1=Even
    input            stop_bit_num,   // 0=1 stop, 1=2 stop
    input            cts_n,          // clear to send (active low)
    output           tx_busy,
    output           tx_done,
    output reg       uart_tx
);
    localparam IDLE   = 3'd0,
               START  = 3'd1,
               DATA   = 3'd2,
               PARITY = 3'd3,
               STOP1  = 3'd4,
               STOP2  = 3'd5;

    reg [2:0] state, next_state;
    reg [7:0] shift_reg;
    reg [2:0] bit_cnt;
    reg       parity_bit;

    wire [2:0] last_bit = 3'd4 + {1'b0, data_bit_num};   // 4..7

    // mat na chon so bit du lieu de tinh parity
    wire [7:0] data_mask = (data_bit_num == 2'b00) ? 8'h1F :
                           (data_bit_num == 2'b01) ? 8'h3F :
                           (data_bit_num == 2'b10) ? 8'h7F : 8'hFF;
    // Even: tong so bit 1 (data + parity) chan ; Odd: le
    wire calc_parity = parity_type ? (^(tx_data & data_mask))
                                   : ~(^(tx_data & data_mask));

    // ---------------- thanh ghi trang thai ----------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) state <= IDLE;
        else          state <= next_state;
    end

    // ---------------- logic chuyen trang thai --------------
    always @(*) begin
        next_state = state;
        case (state)
            IDLE  : if (start_tx && !cts_n && baud_tick) next_state = START;
            START : if (baud_tick) next_state = DATA;
            DATA  : if (baud_tick && bit_cnt == last_bit)
                        next_state = parity_en ? PARITY : STOP1;
            PARITY: if (baud_tick) next_state = STOP1;
            STOP1 : if (baud_tick) next_state = stop_bit_num ? STOP2 : IDLE;
            STOP2 : if (baud_tick) next_state = IDLE;
            default: next_state = IDLE;
        endcase
    end

    // ---------------- datapath: shift register -------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            shift_reg  <= 8'd0;
            bit_cnt    <= 3'd0;
            parity_bit <= 1'b0;
        end
        else begin
            case (state)
                IDLE: if (next_state == START) begin
                          shift_reg  <= tx_data;       // nap du lieu
                          parity_bit <= calc_parity;
                          bit_cnt    <= 3'd0;
                      end
                DATA: if (baud_tick) begin
                          shift_reg <= {1'b0, shift_reg[7:1]};  // dich LSB ra truoc
                          bit_cnt   <= bit_cnt + 3'd1;
                      end
                default: ;
            endcase
        end
    end

    // ---------------- ngo ra uart_tx -----------------------
    always @(*) begin
        case (state)
            START  : uart_tx = 1'b0;
            DATA   : uart_tx = shift_reg[0];
            PARITY : uart_tx = parity_bit;
            default: uart_tx = 1'b1;          // IDLE, STOP1, STOP2
        endcase
    end

    assign tx_busy = (state != IDLE);
    assign tx_done = (state == IDLE);

endmodule
