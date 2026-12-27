// ============================================================
// uart_rx : Khoi thu UART (SIPO), oversampling 16x
//  - 2 tang flip-flop dong bo hoa uart_rx -> rx_sync
//  - phat hien canh xuong de bat dau frame
//  - lay mau start bit tai os_cnt==7, cac bit con lai tai os_cnt==15
//  - rx_done chi phat sau khi kiem tra du so stop bit
// ============================================================
module uart_rx (
    input            PCLK,
    input            PRESETn,
    input            os_tick,
    input            uart_rx,
    input      [1:0] data_bit_num,
    input            parity_en,
    input            parity_type,
    input            stop_bit_num,
    output reg       rx_done,        // xung 1 chu ky khi nhan xong frame hop le
    output reg       parity_error,
    output reg [7:0] rx_data,
    output reg       rts_n
);
    localparam IDLE   = 3'd0,
               START  = 3'd1,
               DATA   = 3'd2,
               PARITY = 3'd3,
               STOP1  = 3'd4,
               STOP2  = 3'd5;

    reg [2:0] state;
    reg [3:0] os_cnt;
    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;
    reg       rx_ff1, rx_sync, rx_prev;

    wire [2:0] last_bit     = 3'd4 + {1'b0, data_bit_num};
    wire       falling_edge = rx_prev & ~rx_sync;

    // du lieu duoc dich vao tu MSB, can chinh lai theo so bit
    wire [7:0] aligned = (data_bit_num == 2'b00) ? {3'b0, shift_reg[7:3]} :
                         (data_bit_num == 2'b01) ? {2'b0, shift_reg[7:2]} :
                         (data_bit_num == 2'b10) ? {1'b0, shift_reg[7:1]} :
                                                   shift_reg;
    wire exp_parity = parity_type ? (^aligned) : ~(^aligned);

    // ---------------- dong bo hoa 2 tang -------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_ff1  <= 1'b1;
            rx_sync <= 1'b1;
            rx_prev <= 1'b1;
        end
        else begin
            rx_ff1  <= uart_rx;
            rx_sync <= rx_ff1;
            rx_prev <= rx_sync;
        end
    end

    // ---------------- FSM thu ------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            state        <= IDLE;
            os_cnt       <= 4'd0;
            bit_cnt      <= 3'd0;
            shift_reg    <= 8'd0;
            rx_data      <= 8'd0;
            rx_done      <= 1'b0;
            parity_error <= 1'b0;
            rts_n        <= 1'b0;
        end
        else begin
            rx_done <= 1'b0;                       // mac dinh: xung 1 chu ky
            case (state)
                IDLE: begin
                    if (falling_edge && !rts_n) begin
                        os_cnt  <= 4'd0;
                        bit_cnt <= 3'd0;
                        state   <= START;
                    end
                end
                START: if (os_tick) begin
                    if (os_cnt == 4'd7) begin          // giua start bit
                        os_cnt <= 4'd0;
                        if (!rx_sync) begin
                            parity_error <= 1'b0;
                            state        <= DATA;
                        end
                        else state <= IDLE;            // glitch
                    end
                    else os_cnt <= os_cnt + 4'd1;
                end
                DATA: if (os_tick) begin
                    if (os_cnt == 4'd15) begin         // giua bit du lieu
                        os_cnt    <= 4'd0;
                        shift_reg <= {rx_sync, shift_reg[7:1]};
                        bit_cnt   <= bit_cnt + 3'd1;
                        if (bit_cnt == last_bit)
                            state <= parity_en ? PARITY : STOP1;
                    end
                    else os_cnt <= os_cnt + 4'd1;
                end
                PARITY: if (os_tick) begin
                    if (os_cnt == 4'd15) begin
                        os_cnt       <= 4'd0;
                        parity_error <= (rx_sync != exp_parity);
                        state        <= STOP1;
                    end
                    else os_cnt <= os_cnt + 4'd1;
                end
                STOP1: if (os_tick) begin
                    if (os_cnt == 4'd15) begin
                        os_cnt <= 4'd0;
                        if (!rx_sync) begin            // framing error
                            rts_n <= 1'b1;
                            state <= IDLE;
                        end
                        else if (stop_bit_num)         // con stop bit thu 2
                            state <= STOP2;
                        else begin                     // 1 stop bit hop le
                            rx_data <= aligned;
                            rx_done <= 1'b1;
                            state   <= IDLE;
                        end
                    end
                    else os_cnt <= os_cnt + 4'd1;
                end
                STOP2: if (os_tick) begin
                    if (os_cnt == 4'd15) begin
                        os_cnt <= 4'd0;
                        if (rx_sync) begin             // stop bit 2 hop le
                            rx_data <= aligned;
                            rx_done <= 1'b1;
                        end
                        else rts_n <= 1'b1;            // framing error o stop 2
                        state <= IDLE;
                    end
                    else os_cnt <= os_cnt + 4'd1;
                end
                default: state <= IDLE;
            endcase
            // sau framing error: nha RTS khi ve IDLE va duong truyen da ve muc 1
            if (state == IDLE && rts_n && rx_sync) rts_n <= 1'b0;
        end
    end

endmodule
