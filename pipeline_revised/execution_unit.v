module execution_unit(
    input [31:0]branchtarget,               //from of, if branch is set
    input [31:0]op1,                        //return-address operand
    input isret,
    input isbeq,isbgt,                  //control signals generated from instuction                     
    input isubr,                   // is unconditional branch
    output isbtaken,                     //control signal generated in EU
    output reg [31:0] branchpc,

    
    input [31:0] op2,Ain,Bin,alurma,alurrw,op2rw,ldresultrw,
    input [31:0]instruction, //first 4 bits 
    input isimm,              
    output reg [31:0] alur,op2out,
    input clk,rst,
    input flag_we,a2,b2,ldf,rw2ex,ma2ex,op2munda
    );

    
  wire w1,w2;   
  reg eq,gt; 
  reg[31:0]A,B;  
                                       //ALU

    wire[3:0]ct;  
    assign ct=instruction[30:27];

    always @(negedge clk or negedge rst) begin
        if (!rst) begin
            A<=32'b0;
            B<=32'b0;
            eq <= 1'b0;
            gt <= 1'b0;
        end else if (flag_we) begin
            eq = (A == B);
            gt = (A > B);
        end
        
        if(rw2ex && ldf &&!ma2ex)begin
            if({a2,b2}==2'b10)A<=ldresultrw;
            else if({a2,b2}==2'b01)B<=ldresultrw;
        end

        else if(rw2ex && !ldf && !ma2ex)begin
            if({a2,b2}==2'b10)A<=alurrw;
            else if({a2,b2}==2'b01)B<=alurrw;
        end

        else if(ma2ex)begin
            if({a2,b2}==2'b10)A<=alurma;
            else if({a2,b2}==2'b01)B<=alurma;
        end 
        else begin
        A<=Ain;
        B<=Bin;
        end

        if(op2munda)op2out<=op2rw;
        else op2out<=op2;
    end

    always@(*)begin
        case(ct)
    
        4'b0000:alur=A+B;
        4'b0001:alur=A-B;
        4'b0010:alur=A*B;
        4'b0011:if (B != 0) begin
            alur = A / B;
        end
        else begin
            alur = 32'b0; 
        end
        4'b0100:if (B != 0) begin
            alur = A % B;
        end
        else begin
            alur = 32'b0; 
        end
        4'b0101:alur=32'b0;

        4'b0110:alur=A&B;
        4'b0111:alur=A|B;
        4'b1000:alur=~B;
        4'b1001:alur=B;
        4'b1010:alur=A<<B[4:0];
        4'b1011:alur=A>>B[4:0];
        4'b1100:alur=$signed(A)>>>B[4:0];        //arthematic shift righ
        4'b1101:alur=32'b0;
        4'b1110:alur=A+B;                       //load adress
        4'b1111:alur=A+B;                       //store adress
        default: alur=32'b0;
        endcase
    end

  assign w1=isbeq & eq;
  assign w2=isbgt & gt;
  assign isbtaken=w1|w2|isubr;

  always @(*)begin
    if(isret)begin
          branchpc = op1;   
    end
    else begin
          branchpc =branchtarget;
    end
    end

endmodule
