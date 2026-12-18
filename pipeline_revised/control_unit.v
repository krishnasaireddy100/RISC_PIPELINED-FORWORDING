module control_unit(
    input [5:0] opcode,                                                       //opcode +imm
    output reg isst,isld,isbeq,isbgt,isret,isimm,iswb,isubr,iscall            // 9 of em, i3 for alu ani direct ichedam
);


always@(*)begin
    
isst=1'b0;
isld=1'b0;   
isbeq=1'b0;
isbgt=1'b0;
isret=1'b0;
isimm=1'b0;
iswb=1'b0;
isubr=1'b0;
iscall=1'b0;

    casez(opcode)
    6'b01111?:isst=1'b1;
    6'b01110?:isld=1'b1;
    6'b10000?:isbeq=1'b1;
    6'b10001?:isbgt=1'b1;
    6'b10100?:isret=1'b1;
    6'b10011?:iscall=1'b1;
    default:;
    endcase

    isimm=opcode[0]|isld|isst;

    if(isret||iscall||opcode[5:1]==5'b10010)begin
        isubr=1'b1;
    end

    case (opcode[5:1])
            5'b00000, 5'b00001, 5'b00010, 5'b00011, 5'b00100,   // add sub mul div mod
            5'b00110, 5'b00111,                                 // and or
            5'b01000, 5'b01001,                                 // not mov
            5'b01010, 5'b01011, 5'b01100,                       // lsl lsr asr
            5'b01110,                                           // ld
            5'b10011: iswb = 1'b1;                              // call
            default:  iswb = 1'b0;                              // cmp nop st beq bgt b ret
        endcase

end

endmodule