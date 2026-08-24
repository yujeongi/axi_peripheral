`timescale 1ns / 1ps

module spi_slave_top (
    input logic clk,
    input logic reset,
    // SPI external
    input logic sclk,
    input logic mosi,
    output logic miso,
    input logic ss_n,  // active low
    // GPIO external
    inout wire [7:0] io_port,
    output logic [7:0] fnd_data,
    output logic [3:0] fnd_com,
    // slave->master send data
    input logic [7:0] sw
);

    // internal
    logic [ 7:0] tx_data;
    logic [ 7:0] rx_data;
    logic        busy;
    logic        done;
    logic [ 7:0] cr;
    logic [ 7:0] idr;
    logic [ 7:0] odr;

    logic [15:0] fnd_data_r;
    logic        first_received;

    // done 1클럭 딜레이
    logic        done_r;
    always_ff @(posedge clk or posedge reset) begin
        if (reset) done_r <= 0;
        else done_r <= done;
    end
    
    always_ff @(posedge clk, posedge reset) begin
        if (reset) begin
            fnd_data_r <= 0;
            first_received <= 1'b0;
        end else if (done_r) begin
            if (!first_received) begin
                fnd_data_r[7:0] <= rx_data;
                first_received  <= 1'b1;
            end else begin
                fnd_data_r[15:8] <= rx_data;
                first_received   <= 1'b0;
            end
        end
    end

    assign tx_data = sw;
    assign cr = 8'h00;

    always_ff @(posedge clk, posedge reset) begin
        if (reset) odr <= 8'h00;
        else if (done_r) odr <= rx_data;
    end

    spi_slave U_SPI_S (
        .clk(clk),
        .reset(reset),
        // external
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .ss_n(ss_n),     // active low
        // internal
        .tx_data(tx_data),
        .rx_data(rx_data),
        .busy(busy),
        .done(done)
    );

    spi_slave_gpio U_S_S_GPIO (
        .cr(cr),
        .idr(idr),
        .odr(odr),
        // external port
        .io_port(io_port)
    );

    fnd_controller_slave U_FND (
        .clk(clk),
        .reset(reset),
        .data_in(fnd_data_r),
        .fnd_com(fnd_com),
        .fnd_data(fnd_data)
    );

endmodule
