`timescale 1ns / 1ps

module spi_slave_gpio (
    // internal port
    input  logic [7:0] cr,
    output logic [7:0] idr,
    input  logic [7:0] odr,
    // external port
    inout  wire [7:0] io_port
);

    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin
            assign io_port[i] = (cr[i]) ? odr[i] : 1'bz;
            assign idr[i]    = (cr[i]) ? 1'bz : io_port[i];  // not 붙음
        end
    endgenerate
endmodule