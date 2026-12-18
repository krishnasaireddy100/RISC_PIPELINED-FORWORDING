module reg_write(input iscall,isld,
    input [31:0] instruction,
    input [31:0] alur,
    input [31:0] ldresult,
    input [31:0] pc,
    input clk,
    output [3:0]adress,
    output reg [31:0]data
    );

    localparam [3:0]Ra=4'b1111;

    assign adress = iscall ? Ra : instruction[25:22];

always@(*)begin


    if({isld,iscall}==2'b10) begin                    //for data to be written in memory
       data=ldresult;
    end

    else if({isld,iscall}==2'b01) begin
         data=pc+4;
    end

    else if({isld,iscall}==2'b00) begin
        data=alur;
    end

    else begin
        data=32'bx;
    end
end
    endmodule
