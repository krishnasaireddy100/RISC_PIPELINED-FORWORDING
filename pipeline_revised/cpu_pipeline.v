// Self-contained five-stage SimpleRISC-style pipeline.
module cpu_pipeline(input wire clk, input wire rst);
    localparam [4:0] OP_NOP  = 5'b01101, 
                     OP_LD   = 5'b01110, 
                     OP_ST   = 5'b01111,
                     OP_BEQ  = 5'b10000, 
                     OP_BGT  = 5'b10001,
                     OP_CALL = 5'b10011, 
                     OP_RET  = 5'b10100;

    reg [31:0] pc;
    reg [31:0] imem [0:1023];
    reg [31:0] dmem [0:1023];
    reg [31:0] rf [0:15];
    integer i;

    initial begin
        for (i = 0; i < 1024; i = i + 1) begin 
            imem[i] = 32'h68000000; 
            dmem[i] = 0; 
        end
        $readmemh("program.hex", imem, 0, 0);
    end

    // Pipeline Stage Registers
    reg [31:0] ifid_pc, ifid_inst;
    reg [31:0] idex_pc, idex_inst, idex_a, idex_b, idex_imm, idex_store;
    reg [31:0] exmem_pc, exmem_inst, exmem_alu, exmem_store;
    reg [31:0] memwb_pc, memwb_inst, memwb_alu, memwb_load;

    wire [4:0] op1 = ifid_inst[31:27], op2 = idex_inst[31:27],
               op3 = exmem_inst[31:27], op4 = memwb_inst[31:27];
    wire imm1 = ifid_inst[26], imm2 = idex_inst[26],
         imm3 = exmem_inst[26], imm4 = memwb_inst[26];
    wire ld1 = (op1 == OP_LD), ld2 = (op2 == OP_LD),
         ld3 = (op3 == OP_LD), ld4 = (op4 == OP_LD);
    wire st2 = (op2 == OP_ST);

    wire rw2of, rw2ex, rw2ma, ma2ex, a1, b1, a2, b2, c2, a3, b3, ldf, op2munda;
    forwording fw (
        .rst(rst), .clk(clk), .isimm1(imm1), .isimm2(imm2),
        .isimm3(imm3), .isimm4(imm4), .isld1(ld1), .isld2(ld2),
        .isld3(ld3), .isld4(ld4), .isst2(st2),
        .inst1(ifid_inst), .inst2(idex_inst), .inst3(exmem_inst), .inst4(memwb_inst),
        .rw2of(rw2of), .rw2ex(rw2ex), .rw2ma(rw2ma), .ma2ex(ma2ex),
        .a1(a1), .b1(b1), .a2(a2), .b2(b2), .c2(c2), .a3(a3), .b3(b3),
        .ldf(ldf), .op2munda(op2munda)
    );

    wire [3:0] rd2 = idex_inst[25:22];
    wire [3:0] rs12 = idex_inst[21:18];
    wire [3:0] rs22 = idex_inst[17:14];
    wire [3:0] dest3 = (op3 == OP_CALL) ? 4'hf : exmem_inst[25:22];
    wire [3:0] dest4 = (op4 == OP_CALL) ? 4'hf : memwb_inst[25:22];

    wire producer3 = (op3 <= 5'b00100) || (op3 >= 5'b00110 && op3 <= 5'b01100) || op3 == OP_LD || op3 == OP_CALL;
    wire producer4 = (op4 <= 5'b00100) || (op4 >= 5'b00110 && op4 <= 5'b01100) || op4 == OP_LD || op4 == OP_CALL;

    wire [31:0] wb_data = (op4 == OP_CALL) ? memwb_pc + 4 : (ld4 ? memwb_load : memwb_alu);
    wire [31:0] mem_data = dmem[exmem_alu[11:2]];

    wire hit_ex_a3 = producer3 && dest3 == rs12;
    wire hit_ex_a4 = producer4 && dest4 == rs12;
    wire hit_ex_b3 = producer3 && dest3 == rs22;
    wire hit_ex_b4 = producer4 && dest4 == rs22;

    wire [31:0] ex_a     = hit_ex_a3 ? (ld3 ? mem_data : exmem_alu) : (hit_ex_a4 ? wb_data : idex_a);
    wire [31:0] ex_b_reg = hit_ex_b3 ? (ld3 ? mem_data : exmem_alu) : (hit_ex_b4 ? wb_data : idex_b);
    wire [31:0] ex_b     = imm2 ? idex_imm : ex_b_reg;

    wire hit_store3 = producer3 && dest3 == rd2;
    wire hit_store4 = producer4 && dest4 == rd2;
    wire [31:0] ex_store_data = hit_store3 ? (ld3 ? mem_data : exmem_alu) : (hit_store4 ? wb_data : idex_store);

    reg [31:0] alu_result;
    always @* begin
        case (idex_inst[30:27])
            4'h0: alu_result = ex_a + ex_b;
            4'h1: alu_result = ex_a - ex_b;
            4'h2: alu_result = ex_a * ex_b;
            4'h3: alu_result = (ex_b == 0) ? 0 : ex_a / ex_b;
            4'h4: alu_result = (ex_b == 0) ? 0 : ex_a % ex_b;
            4'h6: alu_result = ex_a & ex_b;
            4'h7: alu_result = ex_a | ex_b;
            4'h8: alu_result = ~ex_b;
            4'h9: alu_result = ex_b;
            4'ha: alu_result = ex_a << ex_b[4:0];
            4'hb: alu_result = ex_a >> ex_b[4:0];
            4'hc: alu_result = $signed(ex_a) >>> ex_b[4:0];
            default: alu_result = ex_a + ex_b;
        endcase
    end

    wire branch_taken = (op2 == OP_BEQ && ex_a == ex_b_reg) ||
                         (op2 == OP_BGT && $signed(ex_a) > $signed(ex_b_reg)) ||
                         (op2 == OP_CALL) || (op2 == OP_RET);
    wire [31:0] branch_target = (op2 == OP_RET) ? ex_a : idex_pc + {{3{idex_inst[26]}}, idex_inst[26:0], 2'b00};

    wire [3:0] dest2 = (op2 == OP_CALL) ? 4'hf : rd2;
    wire load_use = (op2 == OP_LD && (dest2 == ifid_inst[21:18] || (!ifid_inst[26] && dest2 == ifid_inst[17:14])));
      wire writes4 = (op4 <= 5'b00100) || (op4 >= 5'b00110 && op4 <= 5'b01100) || op4 == OP_LD || op4 == OP_CALL;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            pc <= 0;
            ifid_pc <= 0; ifid_inst <= 32'h68000000;
            idex_pc <= 0; idex_inst <= 32'h68000000;
            idex_a <= 0; idex_b <= 0; idex_imm <= 0; idex_store <= 0;
            exmem_pc <= 0; exmem_inst <= 32'h68000000; exmem_alu <= 0; exmem_store <= 0;
            memwb_pc <= 0; memwb_inst <= 32'h68000000; memwb_alu <= 0; memwb_load <= 0;
            for (i = 0; i < 16; i = i + 1) rf[i] <= 0;
        end else begin
          
            if (writes4 && dest4 != 0) rf[dest4] <= wb_data;

            if (op3 == OP_ST) dmem[exmem_alu[11:2]] <= exmem_store;
            memwb_pc <= exmem_pc; memwb_inst <= exmem_inst;
            memwb_alu <= exmem_alu; memwb_load <= mem_data;

            exmem_pc <= idex_pc; exmem_inst <= idex_inst;
            exmem_alu <= alu_result; exmem_store <= ex_store_data;

            if (branch_taken) begin
                pc <= branch_target;
                ifid_inst <= 32'h68000000; ifid_pc <= 0;
                idex_inst <= 32'h68000000; idex_pc <= 0; 
                idex_a <= 0; idex_b <= 0; idex_imm <= 0; idex_store <= 0;
            end else if (load_use) begin
                idex_inst <= 32'h68000000; idex_pc <= 0; 
                idex_a <= 0; idex_b <= 0; idex_imm <= 0; idex_store <= 0;
            end else begin
                ifid_pc <= pc;
                ifid_inst <= imem[pc[11:2]];
                pc <= pc + 4;
                idex_pc <= ifid_pc; idex_inst <= ifid_inst;
                idex_a <= rf[ifid_inst[21:18]];
                idex_b <= rf[ifid_inst[17:14]];
                idex_store <= rf[ifid_inst[25:22]];
                case (ifid_inst[17:16])
                    2'b00: idex_imm <= {{16{ifid_inst[15]}}, ifid_inst[15:0]};
                    2'b01: idex_imm <= {16'b0, ifid_inst[15:0]};
                    2'b10: idex_imm <= {ifid_inst[15:0], 16'b0};
                    default: idex_imm <= {{16{ifid_inst[15]}}, ifid_inst[15:0]};
                endcase
            end
        end
    end
endmodule