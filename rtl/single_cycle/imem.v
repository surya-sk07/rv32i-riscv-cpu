`timescale 1ns/1ps

module imem #(
    parameter WORDS = 256
)(
    input  wire [31:0] addr,
    output wire [31:0] instr
);
    reg [31:0] mem [0:WORDS-1];

    assign instr = mem[addr[31:2]];
endmodule