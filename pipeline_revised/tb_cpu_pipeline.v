`timescale 1ns/1ps
module tb_cpu_pipeline;
    reg clk=0;
    reg rst=0;
    integer n;
    cpu_pipeline dut(.clk(clk),.rst(rst));
    always #5 clk=~clk;

    function [31:0] addi;
        input [3:0] rd, rs1;
        input [15:0] imm;
        begin addi={5'b00000,1'b1,rd,rs1,2'b01,imm}; end
    endfunction
    function [31:0] add;
        input [3:0] rd, rs1, rs2;
        begin add={5'b00000,1'b0,rd,rs1,rs2,14'b0}; end
    endfunction
    function [31:0] memop;
        input [4:0] op;
        input [3:0] data_or_dest, base;
        input [15:0] offset;
        begin memop={op,1'b1,data_or_dest,base,2'b01,offset}; end
    endfunction

    initial begin
        // Exercises immediate decode, EX forwarding, memory, load-use stall,
        // and forwarding of a loaded value into the following ALU operation.
        dut.imem[0]=addi(4'd1,4'd0,16'd5);
        dut.imem[1]=memop(5'b01111,4'd1,4'd0,16'd0); // store R1 at [R0]
        dut.imem[2]=memop(5'b01110,4'd2,4'd0,16'd0); // load [R0] into R2
        dut.imem[3]=add(4'd3,4'd2,4'd1);
        dut.imem[4]=32'h68000000; // NOP

        rst=0;
        repeat (2) @(posedge clk);
        #1 rst=1;
        repeat (18) @(posedge clk);
        #1;
        if (dut.rf[1] !== 32'd5) $fatal(1,"R1 expected 5, got %0d",dut.rf[1]);
        if (dut.dmem[0] !== 32'd5) $fatal(1,"memory[0] expected 5, got %0d",dut.dmem[0]);
        if (dut.rf[2] !== 32'd5) $fatal(1,"R2 expected 5, got %0d",dut.rf[2]);
        if (dut.rf[3] !== 32'd10) $fatal(1,"R3 expected 10, got %0d",dut.rf[3]);
        $display("PASS: arithmetic, forwarding, memory, and load-use interlock");
        $finish;
    end
endmodule
