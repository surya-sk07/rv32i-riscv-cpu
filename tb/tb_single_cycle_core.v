`timescale 1ns/1ps

module tb_single_cycle_core;
    reg         clk = 0;
    reg         rst = 1;
    wire [31:0] pc_out;
    wire [31:0] instr_out;
    wire [31:0] alu_result_out;

    riscv_single_cycle dut (
        .clk(clk), .rst(rst),
        .pc_out(pc_out), .instr_out(instr_out),
        .alu_result_out(alu_result_out)
    );

    always #5 clk = ~clk;

    integer i;
    initial begin
        $dumpfile("tb/single_cycle_core.vcd");
        $dumpvars(0, tb_single_cycle_core);

        for (i = 0; i < 256; i = i + 1) begin
            dut.u_imem.mem[i] = 32'h00000013; // NOP (addi x0,x0,0)
            dut.u_dmem.mem[i] = 32'd0;
        end
        $readmemh("programs/add_loop.hex", dut.u_imem.mem);

        repeat (2) @(posedge clk);
        rst = 0;

        repeat (10) @(posedge clk);
        #1;

        if (dut.u_dmem.mem[0] !== 32'd12)
            $fatal(1, "FAIL: dmem[0] expected 12, got %0d", dut.u_dmem.mem[0]);
        if (dut.u_rf.regs[4] !== 32'd12)
            $fatal(1, "FAIL: x4 expected 12, got %0d", dut.u_rf.regs[4]);

        $display("PASS: single-cycle core executed add_loop.hex");
        $finish;
    end
endmodule