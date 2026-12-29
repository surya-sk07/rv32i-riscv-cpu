`timescale 1ns/1ps

module tb_fib_core;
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

    integer i, cycles;
    reg     done;
    
    initial begin
        $dumpfile("tb/fib_core.vcd");
        $dumpvars(0, tb_fib_core);

        for (i = 0; i < 256; i = i + 1) begin
            dut.u_imem.mem[i] = 32'h00000013; // NOP
            dut.u_dmem.mem[i] = 32'd0;
        end
        $readmemh("programs/fib.hex", dut.u_imem.mem, 0, 10);

        repeat (2) @(posedge clk);
        rst = 0;

        cycles = 0;
        done   = 1'b0;
        while ((cycles < 200) && !done) begin
            @(posedge clk);
            cycles = cycles + 1;
            if (instr_out == 32'h0000006f) begin
                // Let the final SW from the preceding cycle settle
                repeat (2) @(posedge clk);
                done = 1'b1;
            end
        end

        #1;
        if (dut.u_rf.regs[1] !== 32'd13)
            $fatal(1, "FAIL: x1 expected 13, got %0d", dut.u_rf.regs[1]);
        if (dut.u_dmem.mem[0] !== 32'd13)
            $fatal(1, "FAIL: dmem[0] expected 13, got %0d", dut.u_dmem.mem[0]);

        $display("PASS: fib_core computed fib(7) = 13 in %0d cycles", cycles);
        $finish;
    end
endmodule