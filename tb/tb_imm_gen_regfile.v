`timescale 1ns/1ps

module tb_imm_gen_regfile;
    reg         clk = 0;
    reg         we;
    reg  [4:0]  rs1_addr, rs2_addr, rd_addr;
    reg  [31:0] rd_data;
    wire [31:0] rs1_data, rs2_data;

    reg  [31:0] instr;
    wire [31:0] imm;

    regfile dut_rf (
        .clk(clk), .we(we),
        .rs1_addr(rs1_addr), .rs2_addr(rs2_addr), .rd_addr(rd_addr),
        .rd_data(rd_data), .rs1_data(rs1_data), .rs2_data(rs2_data)
    );

    imm_gen dut_imm (
        .instr(instr), .imm(imm)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb/imm_gen_regfile.vcd");
        $dumpvars(0, tb_imm_gen_regfile);

        we = 0; rs1_addr = 0; rs2_addr = 0; rd_addr = 0; rd_data = 0; instr = 32'd0;

        // Try writing to x0 (must stay 0)
        @(posedge clk);
        we = 1; rd_addr = 5'd0; rd_data = 32'hDEAD_BEEF;
        @(posedge clk);
        we = 0; rs1_addr = 5'd0;
        #1;
        if (rs1_data !== 32'd0) $fatal(1, "x0 was modified");

        // Write x1 = 42, read back on rs1 & rs2
        @(posedge clk);
        we = 1; rd_addr = 5'd1; rd_data = 32'd42;
        @(posedge clk);
        we = 0; rs1_addr = 5'd1; rs2_addr = 5'd0;
        #1;
        if (rs1_data !== 32'd42) $fatal(1, "x1 read mismatch");

        // ADDI x2, x0, -1 immediate check
        instr = 32'hFFF00113;
        #1;
        if (imm !== 32'hFFFF_FFFF) $fatal(1, "I-imm sign-extend failed");

        $display("PASS: imm_gen & regfile");
        $finish;
    end
endmodule