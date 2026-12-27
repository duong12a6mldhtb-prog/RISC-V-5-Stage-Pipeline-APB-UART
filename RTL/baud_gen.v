// ============================================================
// baud_gen : Bo tao toc do baud
//  - baud_tick : 1 xung / 1 chu ky bit  (dung cho UART_TX)
//  - os_tick   : 16 xung / 1 chu ky bit (oversampling cho UART_RX)
//  BAUD_DIV = f_PCLK / Baud_rate, toi thieu = 16
//  os_tick dung bo cong tich luy (moi chu ky cong 16, tran o div)
//  -> trung binh dung 16 os_tick trong div chu ky, khong bi lam tron
// ============================================================
module baud_gen (
    input             PCLK,
    input             PRESETn,
    input      [15:0] baud_div,
    output reg        baud_tick,
    output reg        os_tick
);
    // clamp gia tri chia ve toi thieu 16
    wire [15:0] div    = (baud_div < 16'd16) ? 16'd16 : baud_div;

    reg  [15:0] baud_cnt;
    reg  [16:0] os_acc;                        // bo tich luy, luon < div
    wire [16:0] os_sum = os_acc + 17'd16;

    // bo dem tao baud_tick
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            baud_cnt  <= 16'd0;
            baud_tick <= 1'b0;
        end
        else if (baud_cnt >= div - 16'd1) begin
            baud_cnt  <= 16'd0;
            baud_tick <= 1'b1;
        end
        else begin
            baud_cnt  <= baud_cnt + 16'd1;
            baud_tick <= 1'b0;
        end
    end

    // bo tich luy tao os_tick (16x baud, chia phan so div/16)
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            os_acc  <= 17'd0;
            os_tick <= 1'b0;
        end
        else if (os_sum >= {1'b0, div}) begin
            os_acc  <= os_sum - {1'b0, div};
            os_tick <= 1'b1;
        end
        else begin
            os_acc  <= os_sum;
            os_tick <= 1'b0;
        end
    end

endmodule
