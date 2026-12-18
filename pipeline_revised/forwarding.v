// Forwarding and load-use interlock for the five-stage pipeline.
// Register fields follow the encoding used by the supplied modules:
//   rd = [25:22], rs1 = [21:18], rs2 = [17:14], immediate flag = [26].
module forwording (
    input         rst,
    input         clk,
    input         isimm1,
    input         isimm2,
    input         isimm3,
    input         isimm4,
    input         isld1,
    input         isld2,
    input         isld3,
    input         isld4,
    input         isst2,
    input  [31:0] inst1,
    input  [31:0] inst2,
    input  [31:0] inst3,
    input  [31:0] inst4,
    output reg    rw2of,
    output reg    rw2ex,
    output reg    rw2ma,
    output reg    ma2ex,
    output reg    a1,
    output reg    b1,
    output reg    a2,
    output reg    b2,
    output reg    c2,
    output reg    a3,
    output reg    b3,
    output reg    ldf,
    output reg    op2munda
);

    wire [4:0] op1 = inst1[31:27];
    wire [4:0] op2 = inst2[31:27];
    wire [4:0] op3 = inst3[31:27];
    wire [4:0] op4 = inst4[31:27];

    // Instructions that do not write an architectural destination register.
    function writes_register;
        input [4:0] op;
        begin
            case (op)
                5'b00000, 5'b00001, 5'b00010, 5'b00011, 5'b00100,
                5'b00110, 5'b00111, 5'b01000, 5'b01001,
                5'b01010, 5'b01011, 5'b01100, 5'b01110,
                5'b10011: writes_register = 1'b1;
                default:  writes_register = 1'b0;
            endcase
        end
    endfunction

    wire valid1 = writes_register(op1) || op1 == 5'b10000 || op1 == 5'b10001;
    wire valid2 = writes_register(op2) || op2 == 5'b10000 || op2 == 5'b10001;
    wire valid3 = writes_register(op3) || op3 == 5'b10000 || op3 == 5'b10001;
    wire valid4 = writes_register(op4);
    wire prod3 = valid3 && writes_register(op3);
    wire prod4 = valid4;
    // CALL writes the link register (R15), as in reg_write.v.
    wire [3:0] dest3 = (op3 == 5'b10011) ? 4'hf : inst3[25:22];
    wire [3:0] dest4 = (op4 == 5'b10011) ? 4'hf : inst4[25:22];

    wire hit1_rs1_4 = prod4 && (inst1[21:18] == dest4);
    wire hit1_rs2_4 = !isimm1 && prod4 && (inst1[17:14] == dest4);
    wire hit3_rs1_4 = prod4 && (inst3[21:18] == dest4);
    wire hit3_rs2_4 = !isimm3 && prod4 && (inst3[17:14] == dest4);

    wire hit2_rs1_3 = prod3 && (inst2[21:18] == dest3);
    wire hit2_rs2_3 = !isimm2 && prod3 && (inst2[17:14] == dest3);
    wire hit2_rs1_4 = prod4 && (inst2[21:18] == dest4);
    wire hit2_rs2_4 = !isimm2 && prod4 && (inst2[17:14] == dest4);

    always @(*) begin
        // Defaults prevent inferred latches and stale forwarding selections.
        rw2of = 1'b0;
        rw2ex = 1'b0;
        rw2ma = 1'b0;
        ma2ex = 1'b0;
        a1 = 1'b0;
        b1 = 1'b0;
        a2 = 1'b0;
        b2 = 1'b0;
        c2 = 1'b0;
        a3 = 1'b0;
        b3 = 1'b0;
        ldf = 1'b0;
        op2munda = 1'b0;

        // OF operand forwarding from the write-back stage.
        if (valid1 && (hit1_rs1_4 || hit1_rs2_4)) begin
            rw2of = 1'b1;
            a1 = hit1_rs1_4;
            b1 = hit1_rs2_4;
            ldf = isld4;
        end

        // MA-stage consumer forwarding from write-back.
        if (valid3 && (hit3_rs1_4 || hit3_rs2_4)) begin
            rw2ma = 1'b1;
            a3 = hit3_rs1_4;
            b3 = hit3_rs2_4;
            ldf = isld4;
        end

        // EX-stage: the nearer MA producer wins over WB.
        if (valid2 && (hit2_rs1_3 || hit2_rs2_3)) begin
            ma2ex = 1'b1;
            a2 = hit2_rs1_3;
            b2 = hit2_rs2_3;
        end else if (valid2 && (hit2_rs1_4 || hit2_rs2_4)) begin
            rw2ex = 1'b1;
            a2 = hit2_rs1_4;
            b2 = hit2_rs2_4;
            ldf = isld4;
        end

        // A store's data value is encoded in rd in this design. c2 marks
        // forwarding of that value; op2munda selects the WB value path.
        if (isst2 && prod3 && (inst2[25:22] == dest3)) begin
            ma2ex = 1'b1;
            c2 = 1'b1;
        end else if (isst2 && prod4 && (inst2[25:22] == dest4)) begin
            rw2ex = 1'b1;
            c2 = 1'b1;
            op2munda = 1'b1;
            ldf = isld4;
        end
    end

endmodule


module load_interlock (
    input  [31:0] inst2,
    input  [31:0] inst3,
    output reg    isnopl,
    input         clk,
    input         rst
);
    wire producer_is_load = (inst3[31:27] == 5'b01110);
    wire uses_rs1 = (inst2[21:18] == inst3[25:22]);
    wire uses_rs2 = !inst2[26] && (inst2[17:14] == inst3[25:22]);
    wire consumer_is_valid = (inst2[31:27] != 5'b01101);

    always @(negedge clk or negedge rst) begin
        if (!rst)
            isnopl <= 1'b0;
        else
            isnopl <= producer_is_load && consumer_is_valid &&
                      (uses_rs1 || uses_rs2);
    end
endmodule
