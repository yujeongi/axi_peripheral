`timescale 1ns / 1ps

module fnd_controller_slave (
    input  logic        clk,
    input  logic        reset,
    input  logic [15:0] data_in,
    output logic [ 3:0] fnd_com,
    output logic [ 7:0] fnd_data
);

    logic [3:0] w_digit_1, w_digit_10, w_digit_100, w_digit_1000;
    logic [3:0] w_out_mux;
    logic [1:0] w_digit_sel;
    logic       w_1khz;

    digit_splitter U_DIGIT_SPLIT (
        .digit_in(data_in),
        .digit_1(w_digit_1),
        .digit_10(w_digit_10),
        .digit_100(w_digit_100),
        .digit_1000(w_digit_1000)
    );
    mux_4x1 U_MUX_2x1 (
        .in0    (w_digit_1),     // digit 1
        .in1    (w_digit_10),    // digit 10
        .in2    (w_digit_100),   // digit 10
        .in3    (w_digit_1000),  // digit 10
        .sel    (w_digit_sel),   // to select input
        .out_mux(w_out_mux)
    );
    hex_7seg U_BCD (
        .hex     (w_out_mux),
        .seg_data(fnd_data)
    );
    clk_div_1khz U_CLK_DIV_1KHZ (
        .clk   (clk),
        .reset (reset),
        .o_1khz(w_1khz)
    );
    counter_4 U_COUNTER_2 (
        .clk      (w_1khz),
        .reset    (reset),
        .digit_sel(w_digit_sel)
    );
    decoder_1x4 U_DECODER_1x2 (
        .decoder_in(w_digit_sel),
        .fnd_com   (fnd_com)
    );
endmodule

module clk_div_1khz (
    input  logic clk,
    input  logic reset,
    output logic o_1khz
);

    logic [15:0] counter_reg;  // 16bit FF

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            counter_reg <= 16'd0;
            o_1khz      <= 1'b1;
        end else begin
            counter_reg <= counter_reg + 1;
            if (counter_reg == 50_000 - 1) begin
                counter_reg <= 16'd0;
                o_1khz      <= ~o_1khz;
            end
        end
    end
endmodule

module counter_4 (
    input logic clk,
    input logic reset,
    output logic [1:0] digit_sel
);

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            digit_sel <= 2'b00;
        end else begin
            digit_sel <= digit_sel + 1;
        end
    end

endmodule

module decoder_1x4 (
    input  logic [1:0] decoder_in,
    output logic [3:0] fnd_com
);
    always_comb begin
        case (decoder_in)
            2'b00:   fnd_com = 4'b1110;
            2'b01:   fnd_com = 4'b1101;
            2'b10:   fnd_com = 4'b1011;
            2'b11:   fnd_com = 4'b0111;
            default: fnd_com = 4'b1111;
        endcase
    end
endmodule

module digit_splitter (
    input  [15:0] digit_in,
    output [ 3:0] digit_1,
    output [ 3:0] digit_10,
    output [ 3:0] digit_100,
    output [ 3:0] digit_1000
);

    assign digit_1    = digit_in[3:0];
    assign digit_10   = digit_in[7:4];
    assign digit_100   = digit_in[11:8];
    assign digit_1000   = digit_in[15:12];
endmodule

module mux_4x1 (
    input  logic [3:0] in0,     // digit 1
    input  logic [3:0] in1,     // digit 10
    input  logic [3:0] in2,     // digit 100
    input  logic [3:0] in3,     // digit 1000
    input  logic [1:0] sel,     // to select input
    output logic [3:0] out_mux
);

    always_comb begin
        case (sel)
            2'b00:   out_mux = in0;
            2'b01:   out_mux = in1;
            2'b10:   out_mux = in2;
            2'b11:   out_mux = in3;
            default: out_mux = 4'h0;
        endcase
    end

endmodule

module hex_7seg (
    input  logic [3:0] hex,
    output logic [7:0] seg_data
);

    always_comb begin
        case (hex)
            4'h0: seg_data = 8'hc0;
            4'h1: seg_data = 8'hf9;
            4'h2: seg_data = 8'ha4;
            4'h3: seg_data = 8'hb0;
            4'h4: seg_data = 8'h99;
            4'h5: seg_data = 8'h92;
            4'h6: seg_data = 8'h82;
            4'h7: seg_data = 8'hf8;
            4'h8: seg_data = 8'h80;
            4'h9: seg_data = 8'h90;
            4'hA: seg_data = 8'h88;
            4'hB: seg_data = 8'h83;
            4'hC: seg_data = 8'hc6;
            4'hD: seg_data = 8'ha1;
            4'hE: seg_data = 8'h86;
            4'hF: seg_data = 8'h8e;
            default: seg_data = 8'hff;
        endcase
    end
endmodule
