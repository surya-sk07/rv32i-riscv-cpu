`timescale 1ns/1ps

module riscv_single_cycle #(
    parameter IMEM_WORDS = 256,
    parameter DMEM_WORDS = 256
)(
    input  wire        clk,
    input  wire        rst,
    output wire [31:0] pc_out,
    output wire [31:0] instr_out,
    output wire [31:0] alu_result_out
);
    wire [31:0] pc;
    wire [31:0] pc_plus_4 = pc + 32'd4;
    wire [31:0] instr;

    wire [6:0] opcode = instr[6:0];
    wire [4:0] rd     = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [4:0] rs1    = instr[19:15];
    wire [4:0] rs2    = instr[24:20];
    wire       funct7_5 = instr[30];

    wire        reg_write;
    wire        alu_src;
    wire        mem_write;
    wire [1:0]  result_src;
    wire        branch;
    wire        jump;
    wire        jalr;
    wire        auipc;
    wire        lui;
    wire [3:0]  alu_ctrl;

    wire [31:0] imm;
    wire [31:0] rs1_data, rs2_data;
    wire [31:0] alu_a, alu_b, alu_result;
    wire        alu_zero, alu_lt_s, alu_lt_u;
    wire [31:0] dmem_rdata;
    reg  [31:0] wb_data;

    wire [3:0]  dmem_wmask;
    wire [31:0] dmem_wdata;
    wire [31:0] load_data;

    // Branch evaluation (all 6 RV32I branch types)
    reg branch_taken;
    always @(*) begin
        branch_taken = 1'b0;
        if (branch) begin
            case (funct3)
                3'b000: branch_taken = (rs1_data == rs2_data);                 // BEQ
                3'b001: branch_taken = (rs1_data != rs2_data);                 // BNE
                3'b100: branch_taken = ($signed(rs1_data) < $signed(rs2_data)); // BLT
                3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data));// BGE
                3'b110: branch_taken = (rs1_data < rs2_data);                  // BLTU
                3'b111: branch_taken = (rs1_data >= rs2_data);                 // BGEU
                default: branch_taken = 1'b0;
            endcase
        end
    end

    // Next PC calculation
    wire [31:0] branch_target = pc + imm;
    wire [31:0] jalr_target   = (rs1_data + imm) & ~32'd1;
    wire [31:0] pc_next = jalr ? jalr_target :
                          (jump || branch_taken) ? branch_target :
                          pc_plus_4;

    // ALU operand selection
    assign alu_a = lui   ? 32'd0 :
                   auipc ? pc    :
                   rs1_data;
    assign alu_b = alu_src ? imm : rs2_data;

    // Writeback mux
    always @(*) begin
        case (result_src)
            2'b00:   wb_data = alu_result;
            2'b01:   wb_data = load_data;
            2'b10:   wb_data = pc_plus_4;
            default: wb_data = alu_result;
        endcase
    end

    pc u_pc (
        .clk(clk), .rst(rst),
        .pc_next(pc_next), .pc(pc)
    );

    imem #(.WORDS(IMEM_WORDS)) u_imem (
        .addr(pc), .instr(instr)
    );

    control_unit u_ctrl (
        .opcode(opcode), .funct3(funct3), .funct7_5(funct7_5),
        .reg_write(reg_write), .alu_src(alu_src), .mem_write(mem_write),
        .result_src(result_src), .branch(branch), .jump(jump),
        .jalr(jalr), .auipc(auipc), .lui(lui), .alu_ctrl(alu_ctrl)
    );

    imm_gen u_imm (
        .instr(instr), .imm(imm)
    );

    regfile u_rf (
        .clk(clk), .we(reg_write),
        .rs1_addr(rs1), .rs2_addr(rs2), .rd_addr(rd),
        .rd_data(wb_data), .rs1_data(rs1_data), .rs2_data(rs2_data)
    );

    alu u_alu (
        .a(alu_a), .b(alu_b), .alu_ctrl(alu_ctrl),
        .result(alu_result), .zero(alu_zero),
        .lt_signed(alu_lt_s), .lt_unsigned(alu_lt_u)
    );

    lsu_align u_lsu (
        .funct3(funct3),
        .addr_offset(alu_result[1:0]),
        .mem_write(mem_write),
        .rs2_data(rs2_data),
        .dmem_rdata(dmem_rdata),
        .wmask(dmem_wmask),
        .wdata_aligned(dmem_wdata),
        .load_data(load_data)
    );

    dmem #(.WORDS(DMEM_WORDS)) u_dmem (
        .clk(clk),
        .we(mem_write),
        .wmask(dmem_wmask),
        .addr(alu_result),
        .wdata(dmem_wdata),
        .rdata(dmem_rdata)
    );

    assign pc_out         = pc;
    assign instr_out      = instr;
    assign alu_result_out = alu_result;
endmodule