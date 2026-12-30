module tb_addinstruction;
    logic        clk_i;
    logic        rstn_i;
    logic [31:0] next_pc;     // pc_counter girişi
    logic [31:0] pc;          // pc_counter çıkışı, imem ve pc_increment girişi
    logic [31:0] instruction; // imem çıkışı, decoder girişi
    logic [4:0]  rd;          // decoder çıkışı, RF girişi
    logic [4:0]  rs1;         // decoder çıkışı, RF girişi
    logic [4:0]  rs2;         // decoder çıkışı, RF girişi
    logic [31:0] write_data;  // data mem girişi, ALU çıkışı, mux_data_mem_çıkışı girişi
    logic [31:0] read_data1;  // RF çıkışı, ALU girişi
    logic [31:0] read_data2;  // RF çıkışı, mux_rs2_imm girişi store_unit girişi
    logic [6:0] opcodeout;  //decoder çıkışı cu girişi
    logic [2:0] func3; //decoder çıkışı cu girişi
    logic [6:0] func7; //decoder çıkışı cu girişi
    logic [24:0] immediateItype; //decoder çıkışı sign extend girişi
    logic [31:0] imm_out_from_sgnext; //sgnext çıkışı mux_rs2_imm girişi
    logic [31:0]mux_out_rs2orimm; //mux çıkışı alu girişi
    logic [31:0]mux_out_aluormem; //mux çıkışı rf girişi
    logic [31:0]rdata_mem_out; //data mem çıkış lblhlw giriş
    logic [31:0]lbdiv_mux;
    logic [3:0] wstrb ; //store_unit çıkışı data mem girişi
    logic [31:0] wdata; // store unit çıkışı data mem girişi
    logic [31:0] pc_jumped; // branch unit çıkışı pc_src_mux girişi
    logic [31:0] pc_incremented; //pc +4 çıkışı pc_src_mux girişi



    logic [3:0] alu_control; //cu çıkışı alu girişi
    logic reg_write; //cu çıkışı RF girişi
    logic alu_src; //cu çıkışı mux_rs2_imm girişi
    logic [2:0] imm_src; //cu çıkışı sgnextend girişi
    logic [1:0] result_src; //cu çıkışı mem_mux girişi
    logic mem_write; //cu çıkışı store_unit girişi
    logic zero;
    logic [1:0] pc_src;


    logic [31:0] dbg_x0,  dbg_x1,  dbg_x2,  dbg_x3,  dbg_x4,  dbg_x5,  dbg_x6,  dbg_x7,
                 dbg_x8,  dbg_x9,  dbg_x10, dbg_x11, dbg_x12, dbg_x13, dbg_x14, dbg_x15,
                 dbg_x16, dbg_x17, dbg_x18, dbg_x19, dbg_x20, dbg_x21, dbg_x22, dbg_x23,
                 dbg_x24, dbg_x25, dbg_x26, dbg_x27, dbg_x28, dbg_x29, dbg_x30, dbg_x31;

    assign dbg_x0  = u_rf.registers[0];
    assign dbg_x1  = u_rf.registers[1];
    assign dbg_x2  = u_rf.registers[2];
    assign dbg_x3  = u_rf.registers[3];
    assign dbg_x4  = u_rf.registers[4];
    assign dbg_x5  = u_rf.registers[5];
    assign dbg_x6  = u_rf.registers[6];
    assign dbg_x7  = u_rf.registers[7];
    assign dbg_x8  = u_rf.registers[8];
    assign dbg_x9  = u_rf.registers[9];
    assign dbg_x10 = u_rf.registers[10];
    assign dbg_x11 = u_rf.registers[11];
    assign dbg_x12 = u_rf.registers[12];
    assign dbg_x13 = u_rf.registers[13];
    assign dbg_x14 = u_rf.registers[14];
    assign dbg_x15 = u_rf.registers[15];
    assign dbg_x16 = u_rf.registers[16];
    assign dbg_x17 = u_rf.registers[17];
    assign dbg_x18 = u_rf.registers[18];
    assign dbg_x19 = u_rf.registers[19];
    assign dbg_x20 = u_rf.registers[20];
    assign dbg_x21 = u_rf.registers[21];
    assign dbg_x22 = u_rf.registers[22];
    assign dbg_x23 = u_rf.registers[23];
    assign dbg_x24 = u_rf.registers[24];
    assign dbg_x25 = u_rf.registers[25];
    assign dbg_x26 = u_rf.registers[26];
    assign dbg_x27 = u_rf.registers[27];
    assign dbg_x28 = u_rf.registers[28];
    assign dbg_x29 = u_rf.registers[29];
    assign dbg_x30 = u_rf.registers[30];
    assign dbg_x31 = u_rf.registers[31];


    logic [31:0] ram_0, ram_1, ram_2, ram_3, ram_4,
                 ram_5, ram_6, ram_7, ram_8, ram_9;

    assign ram_0 = u_dmem.RAM[0];
    assign ram_1 = u_dmem.RAM[1];
    assign ram_2 = u_dmem.RAM[2];
    assign ram_3 = u_dmem.RAM[3];
    assign ram_4 = u_dmem.RAM[4];
    assign ram_5 = u_dmem.RAM[5];
    assign ram_6 = u_dmem.RAM[6];
    assign ram_7 = u_dmem.RAM[7];
    assign ram_8 = u_dmem.RAM[8];
    assign ram_9 = u_dmem.RAM[9];




    

    pc_counter u_pc (
        .clk_i   (clk_i),
        .rstn_i  (rstn_i),
        .next_pc (next_pc),
        .pc      (pc)
    );

    instruction_memory u_imem (
        .pc          (pc),
        .instruction (instruction)
    );

    pc_increment u_pc_inc (
        .in_pc  (pc),
        .out_pc (pc_incremented)
    );

    decoder u_dec (
        .instruction (instruction),
        .opcodeout   (opcodeout),
        .rd          (rd),
        .func3       (func3),
        .func7       (func7),
        .rs1         (rs1),
        .rs2         (rs2),
        .immediateItype (immediateItype)
    );

    register_file u_rf (
        .clk_i      (clk_i),
        .rstn_i     (rstn_i),
        .reg_write  (reg_write),
        .rs1        (rs1),
        .rs2        (rs2),
        .rd         (rd),
        .write_data (mux_out_aluormem),
        .read_data1 (read_data1),
        .read_data2 (read_data2)
    );

    alu u_alu (
        .rs1  (read_data1),
        .rs2  (mux_out_rs2orimm),
        .rout (write_data),
        .alu_control (alu_control),
        .zero(zero)
    );

    control_unit u_cu (
        .opcode (opcodeout),
        .func3 (func3),
        .func7 (func7),
        .alu_control (alu_control),
        .reg_write (reg_write),
        .imm_src (imm_src),
        .alu_src (alu_src),
        .result_src (result_src),
        .mem_write (mem_write),
        .zero(zero),
        .pc_src(pc_src)
    );

    sign_extend u_sgnext (
        .imm_in (immediateItype),
        .imm_src (imm_src),
        .imm_out (imm_out_from_sgnext)
    
    );

    mux_rs2_imm u_mux_rs2_imm (
        .rs2 (read_data2),
        .alu_src (alu_src),
        .imm (imm_out_from_sgnext),
        .alu_in (mux_out_rs2orimm)
    );

    data_memory u_dmem (
        .addr (write_data),
        .rdata (rdata_mem_out),
        .clk_i (clk_i),
        .wdata (wdata),
        .wstrb (wstrb)
    );

    lh_lb_lw_divider u_load_div (
        .data_mem_out      (rdata_mem_out),
        .func3             (func3),
        .addr_ilk_iki_biti (write_data[1:0]), 
        .outvalue          (lbdiv_mux)
    );


    mux_data_mem_cikisi u_muxy (
        .alu_out      (write_data),
        .data_mem_out (lbdiv_mux),
        .pc_plusfour(pc_incremented),
        .result_src   (result_src),
        .to_rf        (mux_out_aluormem)
    );


    store_unit u_stunit (
        .mem_write(mem_write),
        .func3 (func3),
        .addr (write_data[1:0]),
        .rs2_data (read_data2),
        .wstrb (wstrb),
        .wdata (wdata)
    );

    mux_pc_src u_mux_pc (
        .pc_src(pc_src),
        .pc_plusfour (pc_incremented),
        .pc_jumped (pc_jumped),
        .pc_jumpedjalr(write_data),
        .pc_next (next_pc)
    );


    branch_new_pc_calculator u_branch (
        .immediate(imm_out_from_sgnext),
        .pc (pc),
        .new_pc(pc_jumped)
        
    );









    // Clock üretimi (10ns periyot)
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;

    initial begin
        $dumpfile("tb_addinstruction.vcd");
        $dumpvars(0, tb_addinstruction);

        // Reset at
        rstn_i = 0;
        #10;
        rstn_i = 1;

        // 40 clock çevrimi çalıştır (branch testi ~33 çevrimde 0x80'e kilitlenir)
        for (int i = 1; i <= 40; i++) begin
            @(posedge clk_i); #1;
            $display("Cycle %2d | PC=0x%02h | instr=0x%08h | pc_src=%0b | x5=%0d x6=%0d | x31=%0d",
                     i, pc, instruction, pc_src, u_rf.registers[5], u_rf.registers[6], u_rf.registers[31]);
        end

        // Final özet (Branch testi kontrolü)
        $display("------------------------------------------------------------");
        $display("FINAL | x10..x16 = %0d %0d %0d %0d %0d %0d %0d (Beklenen: hepsi 1)",
                 u_rf.registers[10], u_rf.registers[11], u_rf.registers[12],
                 u_rf.registers[13], u_rf.registers[14], u_rf.registers[15], u_rf.registers[16]);
        $display("FINAL | x5=%0d (Beklenen: 0) | x6=%0d (Beklenen: 30) | x31=%0d (Beklenen: 0)",
                 u_rf.registers[5], u_rf.registers[6], u_rf.registers[31]);
        $display("------------------------------------------------------------");

        $finish;
    end
    

endmodule