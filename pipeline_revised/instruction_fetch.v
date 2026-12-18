module instruction_fetch(
    input isbtaken ,
    input [31:0] branchpc,
    input clk,
    output reg [31:0] pc,
    input fetch_en,
    input rst
    );

    always @(negedge clk or negedge rst)begin

        if(!rst) pc<=32'b0;                                                                              

        else if (fetch_en)
            pc <= isbtaken ? branchpc : pc + 4;

end

endmodule
    
