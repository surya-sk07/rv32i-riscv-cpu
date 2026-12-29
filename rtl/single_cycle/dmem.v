`timescale 1ns/1ps

module dmem #(
    parameter WORDS = 256
)(
    input  wire        clk,
    input  wire        we,
    input  wire [3:0]  wmask,     // per-byte write enable
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output wire [31:0] rdata
);
    reg [31:0] mem [0:WORDS-1];
    wire [31:0] word_addr = addr[31:2];

    assign rdata = mem[word_addr];

    always @(posedge clk) begin
        if (we) begin
            if (wmask[0]) mem[word_addr][7:0]   <= wdata[7:0];
            if (wmask[1]) mem[word_addr][15:8]  <= wdata[15:8];
            if (wmask[2]) mem[word_addr][23:16] <= wdata[23:16];
            if (wmask[3]) mem[word_addr][31:24] <= wdata[31:24];
        end
    end
endmodule