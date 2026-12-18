// Legacy pipeline building blocks retained for compatibility. The
// self-contained cpu_pipeline top-level does not instantiate these modules.
module reg_16(input [3:0] adress1, adress2, output [31:0] op1, op2,
              input [31:0] data, input [3:0] adress,
              input iswb, en, clk, rst);
    reg [31:0] regs [0:15];
    integer i;
    assign op1=regs[adress1];
    assign op2=regs[adress2];
    always @(negedge clk or negedge rst) begin
        if (!rst) for (i=0;i<16;i=i+1) regs[i]<=0;
        else if (iswb && en) regs[adress]<=data;
    end
endmodule

module data_mem(input [31:0] op2, alur, alurrw,
                input isld, isst, data_mem_en, rw2ma, clk,
                output reg [31:0] ldresult);
    reg [31:0] mem [0:1023];
    wire [31:0] address=rw2ma ? alurrw : alur;
    always @(negedge clk) begin
        if (data_mem_en && isld) ldresult<=mem[address[11:2]];
        else if (data_mem_en && isst) mem[address[11:2]]<=op2;
    end
endmodule

module code_mem(input [31:0] pc, output reg [31:0] instruction,
                input clk, code_mem_en);
    reg [31:0] mem [0:1023];
    initial $readmemh("program.hex",mem,0,0);
    always @(negedge clk) if (code_mem_en) instruction<=mem[pc[11:2]];
endmodule

module ifof(input clk,rst,isbtaken, input [31:0] pc,instruction,
             output reg [31:0] pc_out,instruction_out);
    always @(posedge clk or negedge rst) begin
        if (!rst) begin pc_out<=0; instruction_out<=32'h68000000; end
        else begin
            pc_out<=pc;
            instruction_out<=isbtaken ? 32'h68000000 : instruction;
        end
    end
endmodule

module ofex(input clk,rst,flush,stall,
    input [31:0] pc,instruction,branchtarget,A,B,op2,
    output reg [31:0] pc_out,instruction_out,branchtarget_out,A_out,B_out,op2_out,
    input isst,isld,isbeq,isbgt,isret,isimm,iswb,isubr,iscall,
    output reg isst_out,isld_out,isbeq_out,isbgt_out,isret_out,isimm_out,
                 iswb_out,isubr_out,iscall_out);
    always @(posedge clk or negedge rst) begin
        if (!rst || flush) begin
            pc_out<=0; instruction_out<=32'h68000000; branchtarget_out<=0;
            A_out<=0; B_out<=0; op2_out<=0;
            isst_out<=0; isld_out<=0; isbeq_out<=0; isbgt_out<=0;
            isret_out<=0; isimm_out<=0; iswb_out<=0; isubr_out<=0; iscall_out<=0;
        end else if (!stall) begin
            pc_out<=pc; instruction_out<=instruction; branchtarget_out<=branchtarget;
            A_out<=A; B_out<=B; op2_out<=op2;
            isst_out<=isst; isld_out<=isld; isbeq_out<=isbeq; isbgt_out<=isbgt;
            isret_out<=isret; isimm_out<=isimm; iswb_out<=iswb;
            isubr_out<=isubr; iscall_out<=iscall;
        end
    end
endmodule

module exma(input clk,rst,
    input [31:0] pc,instruction,control,alur,op2,
    output reg [31:0] pc_out,instruction_out,control_out,alur_out,op2_out);
    always @(posedge clk or negedge rst) begin
        if (!rst) begin pc_out<=0; instruction_out<=32'h68000000;
            control_out<=0; alur_out<=0; op2_out<=0; end
        else begin pc_out<=pc; instruction_out<=instruction;
            control_out<=control; alur_out<=alur; op2_out<=op2; end
    end
endmodule

module marw(input clk,rst,
    input [31:0] pc,instruction,alur,ldresult,op2,
    output reg [31:0] pc_out,instruction_out,alur_out,ldresult_out,op2_out);
    always @(posedge clk or negedge rst) begin
        if (!rst) begin pc_out<=0; instruction_out<=32'h68000000;
            alur_out<=0; ldresult_out<=0; op2_out<=0; end
        else begin pc_out<=pc; instruction_out<=instruction; alur_out<=alur;
            ldresult_out<=ldresult; op2_out<=op2; end
    end
endmodule
