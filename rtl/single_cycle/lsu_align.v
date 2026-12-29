`timescale 1ns/1ps

module lsu_align (
    input  wire [2:0]  funct3,
    input  wire [1:0]  addr_offset,
    input  wire        mem_write,
    input  wire [31:0] rs2_data,
    input  wire [31:0] dmem_rdata,
    output reg  [3:0]  wmask,
    output reg  [31:0] wdata_aligned,
    output reg  [31:0] load_data
);
    reg [7:0]  byte_lane;
    reg [15:0] half_lane;

    // Store lane steering & byte mask
    always @(*) begin
        wmask         = 4'b0000;
        wdata_aligned = 32'd0;

        if (mem_write) begin
            case (funct3)
                3'b000: begin // SB
                    wmask = 4'b0001 << addr_offset;
                    case (addr_offset)
                        2'd0: wdata_aligned = {24'd0, rs2_data[7:0]};
                        2'd1: wdata_aligned = {16'd0, rs2_data[7:0], 8'd0};
                        2'd2: wdata_aligned = {8'd0,  rs2_data[7:0], 16'd0};
                        2'd3: wdata_aligned = {       rs2_data[7:0], 24'd0};
                    endcase
                end
                3'b001: begin // SH (aligned offsets 0 and 2)
                    if (addr_offset[0] == 1'b0) begin
                        wmask = 4'b0011 << addr_offset;
                        wdata_aligned = addr_offset[1] ?
                            {rs2_data[15:0], 16'd0} : {16'd0, rs2_data[15:0]};
                    end
                end
                3'b010: begin // SW
                    wmask         = 4'b1111;
                    wdata_aligned = rs2_data;
                end
                default: ;
            endcase
        end
    end

    // Load extraction & sign/zero extension
    always @(*) begin
        case (addr_offset)
            2'd0: byte_lane = dmem_rdata[7:0];
            2'd1: byte_lane = dmem_rdata[15:8];
            2'd2: byte_lane = dmem_rdata[23:16];
            2'd3: byte_lane = dmem_rdata[31:24];
        endcase

        half_lane = addr_offset[1] ? dmem_rdata[31:16] : dmem_rdata[15:0];

        case (funct3)
            3'b000:  load_data = {{24{byte_lane[7]}}, byte_lane}; // LB
            3'b001:  load_data = {{16{half_lane[15]}}, half_lane}; // LH
            3'b010:  load_data = dmem_rdata;                       // LW
            3'b100:  load_data = {24'd0, byte_lane};               // LBU
            3'b101:  load_data = {16'd0, half_lane};               // LHU
            default: load_data = dmem_rdata;
        endcase
    end
endmodule