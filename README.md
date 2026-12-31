# RV32I Single-Cycle İşlemci

İşlemci, temel **RV32I** komut kümesindeki toplam 37 komutu desteklemektedir ve tümü simülasyonla doğrulanmıştır:

ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND, ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI, LB, LH, LW, LBU, LHU, SB, SH, SW, BEQ, BNE, BLT, BGE, BLTU, BGEU, JAL, JALR, LUI, AUIPC

## Bellek Dosyaları

* **`imem.mem`:** Instruction memory (komut belleği) içeriğini tutar. Çalıştırılacak makine kodları her satırda bir 32-bit hex komut olacak şekilde buraya yazılır.
* **`data.mem`:** Data memory (veri belleği) başlangıç içeriğini tutar. Load/Store komutlarının okuyup yazacağı veriler her satırda bir 32-bit hex word olacak şekilde tanımlanır.

## Çalıştırma

Makefile dosyasıyla terminale aşağıdaki komutu yazmak simülasyonu derlemek ve dalga formunu açmak için yeterlidir (Verilator ve GTKWave gerektirir):

```bash
make wave



