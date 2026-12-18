module opcode_fetch(
    input [31:0] instruction,
    input [31:0] pc,
    input clk,
    input isret,
    input isst,a1,b1,ldf,rw2of,isimm,
    output [3:0]adress1,
    output [3:0]adress2,
    input [31:0]op1,
    input [31:0]op2,
    input  [31:0] ldresult,
     input  [31:0] alur,
    output reg[31:0] branchtarget,
    output reg [31:0]A,B
    );    


    reg [31:0]w1;
    localparam [3:0]Ra=4'b1111;
    reg [31:0]immx;
    wire [15:0]imm;
    wire [1:0]modif;
    wire [31:0]ins1;
    assign imm=instruction[15:0];
    assign modif=instruction[17:16];
    assign ins1= {{3{instruction[26]}}, instruction[26:0], 2'b00};


    assign adress1=isret?Ra:instruction[21:18];
    assign adress2=isst?instruction[25:22]:instruction[17:14];
    
    always @(*) begin
        
        if (modif==2'b00) begin
            immx={{16{imm[15]}},imm};
        end

        else if (modif==2'b01) begin
            immx={{16{1'b0}},imm};
        end

        else if(modif==2'b10)begin
            immx={imm,{16{1'b0}}};
        end
        else begin
            immx={{16{imm[15]}},imm};
        end  
    end

         always @(negedge clk) begin

        branchtarget<=pc-4+ins1;

        if(rw2of)begin
            if(ldf && {a1,b1}==2'b01) A<=ldresult;           
            else if(ldf && {a1,b1}==2'b10)w1<=ldresult;

            else if(!ldf && {a1,b1}==2'b01)A<=alur;
            else if(!ldf && {a1,b1}==2'b10)w1<=alur;
        end
        else w1<=op2;

        if(isimm)B<=immx;
        else B<=w1;
        
    end

endmodule
