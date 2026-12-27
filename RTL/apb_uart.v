// ============================================================
// apb_uart : Top cua khoi UART (APB slave)
//   RegFile + Baud_gen + UART_TX + UART_RX
// ============================================================
module apb_uart (
    input         PCLK,
    input         PRESETn,
    input         PSEL,
    input         PENABLE,
    input         PWRITE,
    input  [31:0] PADDR,
    input  [31:0] PWDATA,
    input  [3:0]  PSTRB,
    output [31:0] PRDATA,
    output        PREADY,
    output        PSLVERR,
    output        uart_tx,
    input         uart_rx,
    input         cts_n,
    output        rts_n
);
    wire [7:0]  tx_data, rx_data;
    wire [1:0]  data_bit_num;
    wire        stop_bit_num, parity_en, parity_type, start_tx;
    wire [15:0] baud_div;
    wire        tx_busy, tx_done, rx_done, parity_error;
    wire        baud_tick, os_tick;

    apb_uart_regfile u_regfile (
        .PCLK(PCLK), .PRESETn(PRESETn),
        .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PSTRB(PSTRB),
        .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR),
        .tx_data(tx_data), .data_bit_num(data_bit_num),
        .stop_bit_num(stop_bit_num), .parity_en(parity_en),
        .parity_type(parity_type), .start_tx(start_tx),
        .baud_div(baud_div),
        .tx_busy(tx_busy), .tx_done(tx_done),
        .rx_data(rx_data), .rx_done(rx_done),
        .parity_error(parity_error));

    baud_gen u_baud_gen (
        .PCLK(PCLK), .PRESETn(PRESETn), .baud_div(baud_div),
        .baud_tick(baud_tick), .os_tick(os_tick));

    uart_tx u_uart_tx (
        .PCLK(PCLK), .PRESETn(PRESETn), .baud_tick(baud_tick),
        .start_tx(start_tx), .tx_data(tx_data),
        .data_bit_num(data_bit_num), .parity_en(parity_en),
        .parity_type(parity_type), .stop_bit_num(stop_bit_num),
        .cts_n(cts_n), .tx_busy(tx_busy), .tx_done(tx_done),
        .uart_tx(uart_tx));

    uart_rx u_uart_rx (
        .PCLK(PCLK), .PRESETn(PRESETn), .os_tick(os_tick),
        .uart_rx(uart_rx), .data_bit_num(data_bit_num),
        .parity_en(parity_en), .parity_type(parity_type),
        .stop_bit_num(stop_bit_num), .rx_done(rx_done),
        .parity_error(parity_error), .rx_data(rx_data), .rts_n(rts_n));

endmodule
