//37 RV32I komutunu gerçekleyen modüller

module pc_counter (
    input  logic        clk_i,
    input  logic        rstn_i,
    input  logic [31:0] next_pc,
    output logic [31:0] pc
);

    always_ff @(posedge clk_i or negedge rstn_i) begin
        if (!rstn_i) begin
            pc <= 32'h0000_0000;
        end else begin
            pc <= next_pc;
        end
    end

endmodule

//////////////////////////////////////////////////////////////////////

module pc_increment (
    input  logic [31:0] in_pc,
    output logic [31:0] out_pc
);

    always_comb begin
        out_pc = in_pc + 32'd4;
    end

endmodule

//////////////////////////////////////////////////////////////////////

module instruction_memory #(
    parameter MEM_DEPTH = 1024 
)(
    input  logic [31:0] pc,          
    output logic [31:0] instruction
);

    logic [31:0] mem [0:MEM_DEPTH-1];

    initial begin
        $readmemh("imem.mem", mem);
    end

    assign instruction = mem[pc[11:2]];

endmodule

//////////////////////////////////////////////////////////////////////

module decoder (
    input  logic [31:0] instruction,
    output logic [6:0]  opcodeout,
    output logic [4:0]  rd,
    output logic [2:0]  func3,
    output logic [6:0]  func7,
    output logic [4:0]  rs1,
    output logic [4:0]  rs2,
    output logic [24:0] immediateItype
);
    always_comb begin
        // Varsayılan değerler (latch önlemek için)
        opcodeout      = instruction[6:0];
        rd             = 5'b0;
        func3          = 3'b0;
        func7          = 7'b0;
        rs1            = 5'b0;
        rs2            = 5'b0;
        immediateItype = instruction[31:7] ;

        case (instruction[6:0])
            // R-tipi
            7'b0110011: begin
                rd    = instruction[11:7];
                func3 = instruction[14:12];
                rs1   = instruction[19:15];
                rs2   = instruction[24:20];
                func7 = instruction[31:25];
            end

            // I-tipi (ALU) ve JALR
            7'b1100111,
            7'b0000011,
            7'b0010011: begin
                rd             = instruction[11:7];
                func3          = instruction[14:12];
                rs1            = instruction[19:15];
                func7          = instruction[31:25]; // srli / srai ayrımı için
                
            end

            // S-tipi
            7'b0100011: begin
                
                func3          = instruction[14:12];
                rs1            = instruction[19:15];
                rs2            = instruction[24:20];               
                
                
            end

            //B tipi
            7'b1100011: begin
                func3          = instruction[14:12];
                rs1            = instruction[19:15];
                rs2            = instruction[24:20];               

            end

            //JAL, LUI, AUIPC
            7'b0110111,
            7'b0010111,
            7'b1101111: begin                
                rd    = instruction[11:7];
            end





            default: ; // Varsayılan değerler yukarıda zaten atandı
        endcase
    end
endmodule

//////////////////////////////////////////////////////////////////////

module register_file (
    input  logic        clk_i,
    input  logic        rstn_i,
    input  logic        reg_write,
    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    input  logic [4:0]  rd,
    input  logic [31:0] write_data,
    output logic [31:0] read_data1,
    output logic [31:0] read_data2
);
    

    logic [31:0] registers [0:31];

    always_ff @(posedge clk_i or negedge rstn_i) begin
        if (!rstn_i) begin
            for (int i = 0; i < 32; i++) begin
                registers[i] <= 32'h0;
            end
            // Sadece add testi için geçici başlangıç değerleri istersen yorumu kaldır:
            // registers[1] <= 32'd5;
            // registers[2] <= 32'd3;
        end else if (reg_write && (rd != 5'd0)) begin
            registers[rd] <= write_data;
        end
    end

    assign read_data1 = (rs1 == 5'd0) ? 32'h0 : registers[rs1];
    assign read_data2 = (rs2 == 5'd0) ? 32'h0 : registers[rs2];

endmodule

//////////////////////////////////////////////////////////////////////

module alu (
    input  logic [3:0]  alu_control,
    input  logic [31:0] rs1,
    input  logic [31:0] rs2,
    output logic [31:0] rout,
    output logic zero
);
    always_comb begin
        case (alu_control)

            4'b0000: begin rout = rs1 + rs2; end //ADD
            4'b0001: begin rout = rs1 - rs2; end //SUB
            4'b0010: begin rout = rs1 << rs2[4:0]; end //SLL
            4'b0011: rout = ($signed(rs1) < $signed(rs2)) ? 32'd1 : 32'd0; // SLT
            4'b0100: rout = (rs1 < rs2) ? 32'd1 : 32'd0; // SLTU
            4'b0101: rout = rs1 ^ rs2; // XOR
            4'b0110: rout = rs1 >> rs2[4:0]; // SRL
            4'b0111: rout = $signed(rs1) >>> rs2[4:0]; // SRA
            4'b1000: rout = rs1 | rs2; // OR
            4'b1001: rout = rs1 & rs2; // AND
            4'b1010: rout = rs2; // LUI
            

            default: rout = 32'd0; 
        endcase

    assign zero = (rout == 32'b0);
    end
endmodule



/////////////////////////////////////////////////////////////////////



module control_unit (
    input  logic [6:0] opcode,
    input  logic [2:0] func3,
    input  logic [6:0] func7,
    input logic zero,

    output logic [3:0] alu_control,
    output logic       reg_write,
    output logic       alu_src,
    output logic [2:0] imm_src,
    output logic [1:0] result_src,
    output logic mem_write,
    output logic [1:0] pc_src
    
);
    always_comb begin
        alu_control = 4'b0000;
        reg_write   = 1'b0;
        alu_src     = 1'b0;
        imm_src     = 3'b000;
        result_src = 2'b00;
        mem_write = 1'b0;
        pc_src = 2'b00;

        case (opcode)
            // R-tipi
            7'b0110011: begin
                reg_write = 1'b1;
                alu_src   = 1'b0;
                imm_src     = 3'b000;
                result_src = 2'b00;
                mem_write = 1'b0;
                case (func3)
                    3'b000: begin
                        case (func7)
                            7'b0000000: alu_control = 4'b0000; // ADD
                            7'b0100000: alu_control = 4'b0001; // SUB
                            default: begin
                                alu_control = 4'b0000;
                                reg_write   = 1'b0;
                            end
                        endcase
                    end
                    3'b001: alu_control = 4'b0010; // SLL
                    3'b010: alu_control = 4'b0011; // SLT
                    3'b011: alu_control = 4'b0100; // SLTU
                    3'b100: alu_control = 4'b0101; // XOR
                    3'b101: begin
                        case (func7)
                            7'b0000000: alu_control = 4'b0110; // SRL
                            7'b0100000: alu_control = 4'b0111; // SRA
                            default: begin
                                alu_control = 4'b0000;
                                reg_write   = 1'b0;
                            end
                        endcase
                    end
                    3'b110: alu_control = 4'b1000; // OR
                    3'b111: alu_control = 4'b1001; // AND
                    default: begin
                        alu_control = 4'b0000;
                        reg_write   = 1'b0;
                    end
                endcase
            end

            // I-tipi (ALU)
            
            7'b0010011: begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                imm_src     = 3'b001;
                result_src = 2'b00;
                mem_write = 1'b0;
                case (func3)
                    3'b000: alu_control = 4'b0000; // ADDI
                    3'b001: alu_control = 4'b0010; // SLLI
                    3'b010: alu_control = 4'b0011; // SLTI
                    3'b011: alu_control = 4'b0100; // SLTIU
                    3'b100: alu_control = 4'b0101; // XORI
                    3'b101: begin
                        case (func7)
                            7'b0000000: alu_control = 4'b0110; // SRLI
                            7'b0100000: alu_control = 4'b0111; // SRAI
                            default: begin
                                alu_control = 4'b0000;
                                reg_write   = 1'b0;
                            end
                        endcase
                    end
                    3'b110: alu_control = 4'b1000; // ORI
                    3'b111: alu_control = 4'b1001; // ANDI
                    default: begin
                        alu_control = 4'b0000;
                        reg_write   = 1'b0;
                    end
                endcase
            end

            // I tipi load
            7'b0000011: begin
                result_src = 2'b01;
                alu_control = 4'b0000;
                reg_write   = 1'b1;
                alu_src     = 1'b1;
                imm_src     = 3'b001;
                mem_write = 1'b0;
                
            end


            //S tipi
            7'b0100011: begin
                result_src = 2'b00;
                alu_control = 4'b0000;
                reg_write   = 1'b0;
                alu_src     = 1'b1;
                imm_src     = 3'b010;
                mem_write = 1'b1;
                
            end

            //B tipi
            7'b1100011: begin
                result_src = 2'b00;                
                reg_write   = 1'b0;
                alu_src     = 1'b0;
                imm_src     = 3'b011;
                mem_write = 1'b0;
                case (func3)
                    3'b000: begin alu_control = 4'b0001; pc_src = {1'b0,  zero}; end // beq
                    3'b001: begin alu_control = 4'b0001; pc_src = {1'b0, ~zero}; end // bne
                    3'b100: begin alu_control = 4'b0011; pc_src = {1'b0, ~zero}; end // blt
                    3'b101: begin alu_control = 4'b0011; pc_src = {1'b0,  zero}; end // bge
                    3'b110: begin alu_control = 4'b0100; pc_src = {1'b0, ~zero}; end // bltu
                    3'b111: begin alu_control = 4'b0100; pc_src = {1'b0,  zero}; end // bgeu
                    default: begin alu_control = 4'b0000; pc_src = 2'b00; end
                endcase
                
            end

            //JAL
            7'b1101111: begin
                result_src = 2'b10;
                alu_control = 4'b0000;
                reg_write   = 1'b1;
                alu_src     = 1'b0;
                imm_src     = 3'b100;
                mem_write = 1'b0;
                pc_src = 2'b01;

            end
            //JALR
            7'b1100111: begin
                result_src = 2'b10;
                alu_control = 4'b0000;
                reg_write   = 1'b1;
                alu_src     = 1'b1;
                imm_src     = 3'b001;
                mem_write = 1'b0;
                pc_src = 2'b10;

            end

            // LUI
            7'b0110111: begin
                result_src  = 2'b00;   // ALU çıkışı (src_b)
                alu_control = 4'b1010; // src_b'yi aynen geçir
                reg_write   = 1'b1;
                alu_src     = 1'b1;    // imm_out seç
                imm_src     = 3'b101;  // U-type
                mem_write   = 1'b0;
                pc_src      = 2'b00;   // PC + 4
            end

            // AUIPC
            7'b0010111: begin
                result_src  = 2'b11;   // pc_jumped (PC + imm_out)
                alu_control = 4'b0000; // önemsiz
                reg_write   = 1'b1;
                alu_src     = 1'b0;    // önemsiz
                imm_src     = 3'b101;  // U-type
                mem_write   = 1'b0;
                pc_src      = 2'b00;   // PC + 4
end




            default: begin
                alu_control = 4'b0000;
                reg_write   = 1'b0;
                alu_src     = 1'b0;
                imm_src     = 3'b000;
                result_src = 2'b00;
                pc_src = 2'b00;
                mem_write = 1'b0;
            end
        endcase
    end
endmodule


////////////////////////////////////////////////////////////


module sign_extend (
    input  logic [24:0] imm_in,   // decoder'dan gelen immediateItype
    input  logic [2:0]   imm_src,  // control_unit'ten gelen sinyal
    output logic [31:0] imm_out   // ALU MUX'ına gidecek 32-bit veri
);
    always_comb begin
        case (imm_src)

            //R tipi yada default
            3'b000: imm_out = 32'b0;
            // I-type 
            3'b001: imm_out = {{20{imm_in[24]}}, imm_in[24:13]};

            // S-type 
            3'b010: imm_out = {{20{imm_in[24]}}, imm_in[24:18], imm_in[4:0]};

            // B-type 
            3'b011: imm_out = {{19{imm_in[24]}}, imm_in[24], imm_in[0], imm_in[23:18], imm_in[4:1], 1'b0};

            //J type
            3'b100: imm_out = {{12{imm_in[24]}}, imm_in[12:5], imm_in[13], imm_in[23:14], 1'b0};

            //U type LUI AUIPC
            3'b101: imm_out = {imm_in[24:5], 12'b0};

            default: imm_out = 32'd0;
        endcase
    end
endmodule


/////////////////////////////////////////////////////////////


module mux_rs2_imm (
    input  logic [31:0] rs2,   
    input  logic        alu_src,  // control_unit'ten gelen sinyal
    input logic [31:0] imm,

    output logic [31:0] alu_in
    
);
    always_comb begin
        case (alu_src)
            1'b0: alu_in = rs2; 
            1'b1: alu_in = imm;
            default: alu_in = 32'b0;
        endcase       
    end
endmodule



/////////////////////////////////////////////////////////////




module data_memory (
    input  logic        clk_i,
    input  logic [31:0] addr,   // ALU'dan gelen adres (alu_result)
    input  logic [31:0] wdata,  // store_unit'ten gelen hizalanmış veri
    input  logic [3:0]  wstrb,  // Byte yazma maskesi (0000 ise yazma yapmaz)
    output logic [31:0] rdata   // Asenkron okuma çıkışı (Load için)
);

    // 1024 x 32-bit (4 KB) bellek dizisi
    logic [31:0] RAM [0:1023];

    initial begin
        $readmemh("data.mem", RAM);
    end

    // Asenkron okuma: Load komutları aynı çevrimde veriyi okur
    assign rdata = RAM[addr[11:2]];

    // Senkron yazma: Store komutları saat yükselen kenarında sadece aktif byte'ları yazar
    always_ff @(posedge clk_i) begin
        if (wstrb[0]) RAM[addr[11:2]][7:0]   <= wdata[7:0];
        if (wstrb[1]) RAM[addr[11:2]][15:8]  <= wdata[15:8];
        if (wstrb[2]) RAM[addr[11:2]][23:16] <= wdata[23:16];
        if (wstrb[3]) RAM[addr[11:2]][31:24] <= wdata[31:24];
    end

endmodule


///////////////////////////////////////////////////////////////////////////



module lh_lb_lw_divider (
    input  logic [31:0] data_mem_out,
    input  logic [2:0]  func3,
    input  logic [1:0]  addr_ilk_iki_biti,
    output logic [31:0] outvalue
);

    logic halfword_addr;
    assign halfword_addr = addr_ilk_iki_biti[1];

    always_comb begin
        outvalue = 32'd0; // Latch oluşmaması için varsayılan değer

        case (func3)
            3'b000: begin // lb (Sign-extended Byte)
                case (addr_ilk_iki_biti)
                    2'b00:   outvalue = {{24{data_mem_out[7]}},  data_mem_out[7:0]};
                    2'b01:   outvalue = {{24{data_mem_out[15]}}, data_mem_out[15:8]};
                    2'b10:   outvalue = {{24{data_mem_out[23]}}, data_mem_out[23:16]};
                    2'b11:   outvalue = {{24{data_mem_out[31]}}, data_mem_out[31:24]};
                    default: outvalue = 32'd0;
                endcase
            end

            3'b001: begin // lh (Sign-extended Halfword)
                case (halfword_addr)
                    1'b0:    outvalue = {{16{data_mem_out[15]}}, data_mem_out[15:0]};
                    1'b1:    outvalue = {{16{data_mem_out[31]}}, data_mem_out[31:16]};
                    default: outvalue = 32'd0;
                endcase
            end

            3'b010: begin // lw (Word)
                outvalue = data_mem_out;
            end

            3'b100: begin // lbu (Zero-extended Byte)
                case (addr_ilk_iki_biti)
                    2'b00:   outvalue = {24'd0, data_mem_out[7:0]};
                    2'b01:   outvalue = {24'd0, data_mem_out[15:8]};
                    2'b10:   outvalue = {24'd0, data_mem_out[23:16]};
                    2'b11:   outvalue = {24'd0, data_mem_out[31:24]};
                    default: outvalue = 32'd0;
                endcase
            end

            3'b101: begin // lhu (Zero-extended Halfword)
                case (halfword_addr)
                    1'b0:    outvalue = {16'd0, data_mem_out[15:0]};
                    1'b1:    outvalue = {16'd0, data_mem_out[31:16]};
                    default: outvalue = 32'd0;
                endcase
            end

            default: outvalue = 32'd0;
        endcase
    end

endmodule



///////////////////////////////////////////////////////////////////



module mux_data_mem_cikisi (
    input  logic [31:0] alu_out,
    input  logic [31:0] data_mem_out,
    input logic [31:0] pc_plusfour,
    input logic [31:0] branch_out,
    input  logic [1:0] result_src,
    output logic [31:0] to_rf
);

    always_comb begin
        case (result_src)
            2'b00:    to_rf = alu_out;
            2'b01:    to_rf = data_mem_out;
            2'b10:    to_rf = pc_plusfour;
            2'b11:    to_rf = branch_out;
            default: to_rf = 32'd0;
        endcase
    end

endmodule



///////////////////////////////////////////////////////////////


module store_unit (
    input  logic        mem_write,
    input  logic [2:0]  func3,
    input  logic [1:0]  addr,
    input  logic [31:0] rs2_data,
    output logic [3:0]  wstrb,
    output logic [31:0] wdata
);

    always_comb begin
        wstrb = 4'b0000;
        wdata = 32'd0;

        if (mem_write) begin
            case (func3)
                3'b000: begin // sb (Store Byte)
                    wdata = {4{rs2_data[7:0]}};
                    case (addr)
                        2'b00:   wstrb = 4'b0001;
                        2'b01:   wstrb = 4'b0010;
                        2'b10:   wstrb = 4'b0100;
                        2'b11:   wstrb = 4'b1000;
                        default: wstrb = 4'b0000;
                    endcase
                end

                3'b001: begin // sh (Store Halfword)
                    wdata = {2{rs2_data[15:0]}};
                    case (addr)
                        2'b00:   wstrb = 4'b0011;
                        2'b10:   wstrb = 4'b1100;
                        default: wstrb = 4'b0000;
                    endcase
                end

                3'b010: begin // sw (Store Word)
                    wdata = rs2_data;
                    wstrb = 4'b1111;
                end

                default: begin
                    wstrb = 4'b0000;
                    wdata = 32'd0;
                end
            endcase
        end
    end

endmodule


///////////////////////////////////////////////////////////////////////////


module mux_pc_src (
    input logic [1:0] pc_src,
    input logic [31:0] pc_plusfour,
    input logic [31:0] pc_jumped,
    input logic [31:0] pc_jumpedjalr,


    output logic [31:0] pc_next
);
    always_comb begin
        case (pc_src)
            2'b00: pc_next = pc_plusfour; 
            2'b01: pc_next = pc_jumped; 
            2'b10: pc_next = {pc_jumpedjalr[31:1], 1'b0};

            default: pc_next = 32'b0;
        endcase
        
    end
    
endmodule



/////////////////////////////////////////////////////////////////////////////



module branch_new_pc_calculator (
    input logic [31:0] immediate,
    input logic [31:0] pc,

    output logic [31:0] new_pc
);
    assign new_pc = immediate + pc;
    
endmodule



// 37 komut RV32I single cycle
// terminale make wave yazınca derliyo, obj dosyası oluşturuyo ve gtkwave açıyo.






