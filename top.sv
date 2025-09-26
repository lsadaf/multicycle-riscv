///////////////////////////////////////////////////////////////
// Enums //
///////////////////////////////////////////////////////////////

typedef enum logic[6:0] {r_type_op=7'b0110011, i_type_alu_op=7'b0010011, lw_op=7'b0000011, sw_op=7'b0100011, beq_op=7'b1100011, jal_op=7'b1101111} opcodetype;

// typedef enum logic[4:0] {FETCH=5'b00000, DECODE=5'b00001, DECODEB=5'b00010, DECODEJ=5'b00011,
//                          MEMADRLW=5'b00100, MEMADRSW=5'b00101, EXECUTERADD=5'b01001, EXECUTERSUB=5'b01010,
//                          EXECUTERSLT=5'b01101, EXECUTEROR=5'b01011, EXECUTERAND=5'b01100, EXECUTEIADDI=5'b01111,
//                          EXECUTEIANDI=5'b10000, EXECUTEIORI=5'b10001, EXECUTEISLTI=5'b10010, BEQ=5'b10100, JAL=5'b10011} microinstructions;

typedef enum logic[4:0] {FETCH=5'b00000, FETCHCHECK=5'b00001, DECODE=5'b00010, DECODEB=5'b00011, DECODEJ=5'b00100,
                         MEMADRLW=5'b00101, MEMADRSW=5'b00110, EXECUTERADD=5'b01010, EXECUTERSUB=5'b01011,
                         EXECUTERSLT=5'b01110, EXECUTEROR=5'b01100, EXECUTERAND=5'b01101, EXECUTEIADDI=5'b10000,
                         EXECUTEIANDI=5'b10001, EXECUTEIORI=5'b10010, EXECUTEISLTI=5'b10011, BEQ=5'b10101, JAL=5'b10100} microinstructions;

///////////////////////////////////////////////////////////////
// testbench
//
// Expect simulator to print "Simulation succeeded"
// when the value 25 (0x19) is written to address 100 (0x64)
///////////////////////////////////////////////////////////////

module testbench();

  logic        clk;
  logic        reset;

  logic [31:0] WriteData, DataAdr;
  logic        MemWrite;
  logic [31:0] hash;

  // instantiate device to be tested
  top dut(clk, reset, WriteData, DataAdr, MemWrite);
 
  // initialize test
  initial
    begin
      hash <= 0;
      reset <= 1; # 22; reset <= 0;
    end

  // generate clock to sequence tests
  always
    begin
      clk <= 1; # 5; clk <= 0; # 5;
    end

  // check results
  always @(negedge clk)
    begin
      if(MemWrite) begin
        if(DataAdr === 100 & WriteData === 25) begin
          $display("Simulation succeeded");
     $display("hash = %h", hash);
          $stop;
        end else if (DataAdr !== 96) begin
          $display("Simulation failed");
         
          $display("DataAdr is %d, %h", DataAdr, DataAdr);
          $stop;
        end
      end
    end

  // Make 32-bit hash of instruction, PC, ALU
  always @(negedge clk)
    if (~reset) begin
      hash = hash ^ dut.rvuprog.dp.Instr ^ dut.rvuprog.dp.PC;
      if (MemWrite) hash = hash ^ WriteData;
      hash = {hash[30:0], hash[9] ^ hash[29] ^ hash[30] ^ hash[31]};
    end

endmodule
/**
module testbench();

  logic        clk;
  logic        reset;
  
  opcodetype  op;
  logic [2:0] funct3;
  logic       funct7b5;
  logic       Zero;
  logic [1:0] ImmSrc;
  logic [1:0] ALUSrcA, ALUSrcB;
  logic [1:0] ResultSrc;
  logic       AdrSrc;
  logic [2:0] ALUControl;
  logic       IRWrite, PCWrite;
  logic       RegWrite, MemWrite;
  
  logic [31:0] vectornum, errors;
  logic [39:0] testvectors[10000:0];
  
  logic        new_error;
  logic [15:0] expected;
  logic [6:0]  hash;


  // instantiate device to be tested
  controller dut(clk, reset, op, funct3, funct7b5, Zero,
                 ImmSrc, ALUSrcA, ALUSrcB, ResultSrc, AdrSrc, ALUControl, IRWrite, PCWrite, RegWrite, MemWrite);
  
  // generate clock
  always 
    begin
      clk = 1; #5; clk = 0; #5;
    end

  // at start of test, load vectors and pulse reset
  initial
    begin
      $readmemb("controller.tv", testvectors);
      vectornum = 0; errors = 0; hash = 0;
      reset = 1; #22; reset = 0;
    end
	 
  // apply test vectors on rising edge of clk
  always @(posedge clk)
    begin
      #1; {op, funct3, funct7b5, Zero, expected} = testvectors[vectornum];
    end

  // check results on falling edge of clk
  always @(negedge clk)
    if (~reset) begin // skip cycles during reset
      new_error=0; 

      if ((ImmSrc!==expected[15:14])&&(expected[15:14]!==2'bxx))  begin
        $display("   ImmSrc = %b      Expected %b", ImmSrc,     expected[15:14]);
        new_error=1;
      end
      if ((ALUSrcA!==expected[13:12])&&(expected[13:12]!==2'bxx)) begin
        $display("   ALUSrcA = %b     Expected %b", ALUSrcA,    expected[13:12]);
        new_error=1;
      end
      if ((ALUSrcB!==expected[11:10])&&(expected[11:10]!==2'bxx)) begin
        $display("   ALUSrcB = %b     Expected %b", ALUSrcB,    expected[11:10]);
        new_error=1;
      end
      if ((ResultSrc!==expected[9:8])&&(expected[9:8]!==2'bxx))   begin
        $display("   ResultSrc = %b   Expected %b", ResultSrc,  expected[9:8]);
        new_error=1;
      end
      if ((AdrSrc!==expected[7])&&(expected[7]!==1'bx))           begin
        $display("   AdrSrc = %b       Expected %b", AdrSrc,     expected[7]);
        new_error=1;
      end
      if ((ALUControl!==expected[6:4])&&(expected[6:4]!==3'bxxx)) begin
        $display("   ALUControl = %b Expected %b", ALUControl, expected[6:4]);
        new_error=1;
      end
      if ((IRWrite!==expected[3])&&(expected[3]!==1'bx))          begin
        $display("   IRWrite = %b      Expected %b", IRWrite,    expected[3]);
        new_error=1;
      end
      if ((PCWrite!==expected[2])&&(expected[2]!==1'bx))          begin
        $display("   PCWrite = %b      Expected %b", PCWrite,    expected[2]);
        new_error=1;
      end
      if ((RegWrite!==expected[1])&&(expected[1]!==1'bx))         begin
        $display("   RegWrite = %b     Expected %b", RegWrite,   expected[1]);
        new_error=1;
      end
      if ((MemWrite!==expected[0])&&(expected[0]!==1'bx))         begin
        $display("   MemWrite = %b     Expected %b", MemWrite,   expected[0]);
        new_error=1;
      end

      if (new_error) begin
        $display("Error on vector %d: inputs: op = %h funct3 = %h funct7b5 = %h", vectornum, op, funct3, funct7b5);
        errors = errors + 1;
      end
      vectornum = vectornum + 1;
      hash = hash ^ {ImmSrc&{2{expected[15:14]!==2'bxx}}, ALUSrcA&{2{expected[13:12]!==2'bxx}}} ^ {ALUSrcB&{2{expected[11:10]!==2'bxx}}, ResultSrc&{2{expected[9:8]!==2'bxx}}} ^ {AdrSrc&{expected[7]!==1'bx}, ALUControl&{3{expected[6:4]!==3'bxxx}}} ^ {IRWrite&{expected[3]!==1'bx}, PCWrite&{expected[2]!==1'bx}, RegWrite&{expected[1]!==1'bx}, MemWrite&{expected[0]!==1'bx}};
      hash = {hash[5:0], hash[6] ^ hash[5]};
      if (testvectors[vectornum] === 40'bx) begin 
        $display("%d tests completed with %d errors", vectornum, errors);
	      $display("hash = %h", hash);
        $stop;
      end
    end
endmodule
**/
// module testbench();

//   logic        clk;
//   logic        reset;

//   logic [31:0] WriteData, DataAdr;
//   logic        MemWrite;
//   logic [31:0] hash;

//   // instantiate device to be tested
//   top dut(clk, reset, WriteData, DataAdr, MemWrite);
 
//   // initialize test
//   initial
//     begin
//       hash <= 0;
//       reset <= 1; # 22; reset <= 0;
//     end

//   // generate clock to sequence tests
//   always
//     begin
//       clk <= 1; # 5; clk <= 0; # 5;
//     end

//   // check results
//   always @(negedge clk)
//     begin
//       if(MemWrite) begin
//         if(DataAdr === 100 & WriteData === 25) begin
//           $display("Simulation succeeded");
//      $display("hash = %h", hash);
//           $stop;
//         end else if (DataAdr !== 96) begin
//           $display("Simulation failed");
//           $stop;
//         end
//       end
//     end

//   // Make 32-bit hash of instruction, PC, ALU
//   always @(negedge clk)
//     if (~reset) begin
//       hash = hash ^ dut.rvuprog.dp.Instr ^ dut.rvuprog.dp.PC;
//       if (MemWrite) hash = hash ^ WriteData;
//       hash = {hash[30:0], hash[9] ^ hash[29] ^ hash[30] ^ hash[31]};
//     end

// endmodule

///////////////////////////////////////////////////////////////
// top
//
// Instantiates micro-programmed RISC-V processor and memory
///////////////////////////////////////////////////////////////

module top(input  logic        clk, reset,
           output logic [31:0] WriteData, DataAdr,
           output logic        MemWrite);

  logic [31:0] ReadData;
 
  // instantiate processor and memories
  riscvuprog rvuprog(clk, reset, MemWrite, DataAdr,
                     WriteData, ReadData);
  mem mem(clk, MemWrite, DataAdr, WriteData, ReadData);
endmodule

///////////////////////////////////////////////////////////////
// mem
//
// Single-ported RAM with read and write ports
// Initialized with machine language program
///////////////////////////////////////////////////////////////

module mem(input  logic        clk, we,
           input  logic [31:0] a, wd,
           output logic [31:0] rd);

  logic [31:0] RAM[63:0];
 
  initial
      $readmemh("C:/Users/Asus/Desktop/riscvtest.txt",RAM);

  always @(posedge clk)
      $display("Memory: [96]=%0d\n", RAM[96]);

  assign rd = RAM[a[31:2]]; // word aligned

  always_ff @(posedge clk)
    if (we) RAM[a[31:2]] <= wd;
endmodule

///////////////////////////////////////////////////////////////
// riscvuprog
//
// Micro-programmed RISC-V microprocessor
///////////////////////////////////////////////////////////////

module riscvuprog(input  logic        clk, reset,
                  output logic        MemWrite,
                  output logic [31:0] Adr, WriteData,
                  input  logic [31:0] ReadData);

  // Your code goes here
  // Instantiate controller and datapath

  logic PCWrite, ALUSrc, RegWrite, AdrSrc, Zero, IRWrite;
  logic [1:0] ResultSrc, ImmSrc, ALUSrcB, ALUSrcA;
  logic [2:0] ALUControl;
  logic [31:0] Instr;

  flopenr #(32) instrreg(clk, reset, IRWrite, ReadData, Instr);

  opcodetype op;
  always_comb begin
    case (Instr[6:0])
        7'b0110011 : op = r_type_op;
        7'b0010011 : op = i_type_alu_op;
        7'b0000011 : op = lw_op;
        7'b0100011 : op = sw_op;
        7'b1100011 : op = beq_op;
        7'b1101111 : op = jal_op;
		  default: op=r_type_op;
    endcase
  end

  controller c(clk, reset, op, Instr[14:12], Instr[30], Zero,
               ImmSrc, ALUSrcA, ALUSrcB, ResultSrc, AdrSrc, ALUControl, IRWrite, PCWrite, RegWrite, MemWrite);
  datapath dp(clk, reset, ReadData, Instr, PCWrite, AdrSrc, MemWrite, IRWrite, ResultSrc, ALUControl, ALUSrcB, ALUSrcA, ImmSrc, RegWrite,
              Adr, WriteData, Zero);
endmodule

///////////////////////////////////////////////////////////////
// Your modules go here
///////////////////////////////////////////////////////////////

// Describe your non-leaf cells structurally
// Describe your lef cells (mux, flop, alu, etc.) behaviorally
// Exactly follow the micro-programmed processor diagram
// Remember to declare internal signals
// Be consistent with spelling and capitalization
// Be consistent with order of signals in module declarations and instantiations


///////////////////////////////////////////////////////////////
// controller
//
// Micro-programmed RISC-V control unit
///////////////////////////////////////////////////////////////

module controller(input  logic       clk,
                  input  logic       reset,  
                  input  opcodetype  op,
                  input  logic [2:0] funct3,
                  input  logic       funct7b5,
                  input  logic       Zero,
                  output logic [1:0] ImmSrc,
                  output logic [1:0] ALUSrcA, ALUSrcB,
                  output logic [1:0] ResultSrc,
                  output logic       AdrSrc,
                  output logic [2:0] ALUControl,
                  output logic       IRWrite, PCWrite,
                  output logic       RegWrite, MemWrite);
    // Sequencing Logic
    logic [4:0] CAR, CARNext, BranchMicroInstr, MicroInstrAddr;
    logic [31:0] CBR;
    logic CARSrc;

    microinstrlogic mil(op, funct3, funct7b5, CAR, BranchMicroInstr);

    assign CARSrc = MicroInstrAddr == 5'b11111;
    mux2 #(5) carmux(MicroInstrAddr, BranchMicroInstr, CARSrc, CARNext);

    flop #(5) carreg(clk, reset, CARNext, CAR);

    // Control Address Regsiter
    // logic [4:0] CAR;

    // Control Memory
    assign ROMEnable = 1;
    controlrom #(32, 32, 5) rom(clk, ROMEnable, CAR, CBR);

    // Control Buffer Register
    // logic [32:0] CBR;

    // Control Logic
    logic [6:0] opM;
    logic [2:0]funct3M;
    logic funct7b5M, PCWriteM;
    assign PCWrite = CAR == BEQ ? Zero : PCWriteM;
    assign {PCWriteM, RegWrite, MemWrite, IRWrite, AdrSrc, ResultSrc, ALUSrcA, ALUSrcB, ImmSrc, ALUControl, opM, funct3M, funct7b5M, MicroInstrAddr} = CBR;

    always @(negedge clk) begin
        // $display("-----------------------");
        // $display("Ours is = %b%b%b%b%b%b%b%b%b%b", ImmSrc, ALUSrcA, ALUSrcB, ResultSrc, AdrSrc, ALUControl, IRWrite, PCWrite, RegWrite, MemWrite);
        // $display("CARSrc = %b", CARSrc);
        // $display("MicroInstrAddr = %b", MicroInstrAddr);
        // $display("BranchMicroInstr = %b", BranchMicroInstr);
        $display("op = %b", op);
        $display("CAR = %b", CAR);
        $display("ImmSrc = %b, ALUSrcA=%b, ALUSrcB=%b", ImmSrc, ALUSrcA, ALUSrcB);
        // $display("-----------------------");
    end
   
endmodule

// Control Memory ROM

module controlrom #(parameter WIDTH = 32, SIZE = 32, ADDRSIZE = 5)
                   (input logic                    clk,
                    input logic                    en,
                    input logic  [ADDRSIZE - 1:0]  addr,
                    output logic [WIDTH - 1:0]     data);
    reg [WIDTH - 1:0] mem [SIZE - 1:0];  

    always @ (posedge clk) begin
      if (en)
        data <= mem[addr];
      else
        data <= 32'b0; // ?
    end
    initial begin
      $readmemb("C:/Users/Asus/Desktop/micro-instructions.txt", mem);
    end
endmodule

// Micro Instruction Logic

module microinstrlogic(input logic  [6:0] op,
                       input logic  [2:0] funct3,
                       input logic        funct7b5,
                       input logic  [4:0] CAR,
                       output logic [4:0] BranchMicroInstr);
    always_comb begin
        case (CAR)
            FETCHCHECK: begin
                case (op)
                    beq_op: BranchMicroInstr = DECODEB;
                    jal_op: BranchMicroInstr = DECODEJ;
                    default: BranchMicroInstr = DECODE;
                endcase
            end
            DECODE: begin
                case (op)
                lw_op: BranchMicroInstr = MEMADRLW;
                sw_op: BranchMicroInstr = MEMADRSW;
                r_type_op: begin
                      if (funct3 == 3'b000) begin
                        if (funct7b5) BranchMicroInstr = EXECUTERSUB;
                        else BranchMicroInstr = EXECUTERADD;
                      end
                      else if (funct3 == 3'b010) BranchMicroInstr = EXECUTERSLT;
                      else if (funct3 == 3'b110) BranchMicroInstr = EXECUTEROR;
                      else BranchMicroInstr = EXECUTERAND;
                end
                i_type_alu_op: begin
                      if (funct3 == 3'b000) BranchMicroInstr = EXECUTEIADDI;
                      else if (funct3 == 3'b111) BranchMicroInstr = EXECUTEIANDI;
                      else if (funct3 == 3'b110) BranchMicroInstr = EXECUTEIORI;
                      else BranchMicroInstr = EXECUTEISLTI;
                end
                jal_op: BranchMicroInstr = JAL;
                beq_op: BranchMicroInstr = BEQ;
					 default: BranchMicroInstr=CAR;
            endcase
            end
				default:BranchMicroInstr=CAR;
        endcase
    end
endmodule

///////////////////////////////////////////////////////////////
// datapath
//
// RISC-V Multi-Cycle datapath
///////////////////////////////////////////////////////////////

module datapath(input logic clk,
                input logic reset,
                input logic [31:0] ReadData,
                input logic [31:0] Instr,
                input logic PCWrite,
                input logic AdrSrc,
                input logic MemWrite,
                input logic IRWrite,
                input logic [1:0] ResultSrc,
                input logic [2:0] ALUControl,
                input logic [1:0] ALUSrcB,
                input logic [1:0] ALUSrcA,
                input logic [1:0] ImmSrc,
                input logic RegWrite,
                output logic [31:0] Adr,
                output logic [31:0] WriteData,
                output logic Zero);
    logic [31:0] PCNext, ImmExt, A, SrcA, SrcB, RD1, RD2, Data, Result, PC, OldPC, ALUResult, ALUOut;

    always @(negedge clk) begin
      $display("Instr=0x%h, PC=0x%h, OldPC=0x%h", Instr, PC, OldPC);
      $display("MuxFinal: ALUOut=%h, Data=%h, ALUResult=%h, ResultSrc=%h, Result=%h", ALUOut, Data, ALUResult, ResultSrc, Result);
      $display("SrcA=%h, SrcB=%h, ALUControl=%b, ALUResult=%h, Zero=%b", SrcA, SrcB, ALUControl, ALUResult, Zero);
      $display("ALUSrcA=%b, ALUSrcB=%b", ALUSrcA, ALUSrcB);
      $display("PC=%h, ALUResult=%h, AdrSrc=%h, Adr=%h", PC, ALUResult, AdrSrc, Adr);
    end


    flopenr #(32) oldpcreg(clk, reset, IRWrite, PC, OldPC);
    flopenr #(32) pcreg(clk, reset, PCWrite, Result, PC);
    mux2 #(32) adrmux(PC, Result, AdrSrc, Adr);
    regfile rf(clk, RegWrite, Instr[19:15], Instr[24:20], Instr[11:7], Result, RD1, RD2);
    flopr #(32) rd1reg(clk, reset, RD1, A);
    flopr #(32) rd2reg(clk, reset, RD2, WriteData);
    mux3 #(32) srcamux(PC, OldPC, A, ALUSrcA, SrcA);
    mux3 #(32) srcbmux(WriteData, ImmExt, 4, ALUSrcB, SrcB);
    extend ext(Instr[31:7], ImmSrc, ImmExt);
    flopr #(32) rdreg(clk, reset, ReadData, Data);
    alu alu(SrcA, SrcB, ALUControl, ALUResult, Zero);
    flopr #(32) alureg(clk, reset, ALUResult, ALUOut);
    mux3 #(32) resultmux(ALUOut, Data, ALUResult, ResultSrc, Result);

endmodule

///////////////////////////////////////////////////////////////
// Modules //
///////////////////////////////////////////////////////////////

module rom (
  input logic clk,
  input en, //enable
  input [3:0] addr, //address
  output reg [3:0] data //output data
);
 
  reg [3:0] mem [15:0]; //4 bit data and 16 locations
 
  always @ (posedge clk)
    begin
      if (en)
        data <= mem[addr];
      else
        data <= 4'bxxxx;
    end
 
  initial
    begin    
      mem[0] = 4'b0010;
      mem[1] = 4'b0010;
      mem[2] = 4'b1110;
      mem[3] = 4'b0010;
      mem[4] = 4'b0100;
      mem[5] = 4'b1010;
      mem[6] = 4'b1100;
      mem[7] = 4'b0000;
      mem[8] = 4'b1010;
      mem[9] = 4'b0010;
      mem[10] = 4'b1110;
      mem[11] = 4'b0010;
      mem[12] = 4'b0100;
      mem[13] = 4'b1010;
      mem[14] = 4'b1100;
      mem[15] = 4'b0000;
    end    

endmodule

module regfile #(parameter Width = 32)
                (input clk, RegWrite,
                 input [4:0] R1, R2, W1,
                 input [Width-1:0] WD1,
                 output [Width-1:0] RD1, RD2);
    reg [Width-1:0] Register [Width-1:0];
    initial begin
        Register[1] = 32'h00000001;
        Register[2] = 32'h00000002;
        Register[3] = 32'h00000003;
        Register[4] = 32'h00000004;
        Register[5] = 32'h00000005;
        Register[6] = 32'h00000006;
        Register[7] = 32'h00000007;
        Register[8] = 32'h00000008;
        Register[9] = 32'h00000009;
        Register[10] = 32'h00000010;
    end
    always @(posedge clk) begin
        if(RegWrite) Register[W1] <= WD1;
    end
  always @(posedge clk)
      $display("Registers:\nx1=%0d, x2=%0d, x3=%0d, x4=%0d, x5=%0d, x6=%0d, x7=%0d, x8=%0d, x9=%0d, x10=%0d\n", Register[1], Register[2], Register[3], Register[4], Register[5], Register[6], Register[7], Register[8], Register[9], Register[10]);
    assign RD1 = (R1 != 0) ? Register[R1] : 0;
    assign RD2 = (R2 != 0) ? Register[R2] : 0;
endmodule

module alu #(parameter Width = 32)
            (input logic [Width - 1:0] SrcA, SrcB,
             input logic [2:0] ALUControl,
             output logic [Width - 1:0] ALUResult,
             output logic Zero);
    always @(*) begin
        if (ALUControl == 3'b000) ALUResult = SrcA + SrcB;
        else if (ALUControl == 3'b001) ALUResult = SrcA - SrcB;
        else if(ALUControl == 3'b010) ALUResult = SrcA & SrcB;
        else if(ALUControl == 3'b011) ALUResult = SrcA | SrcB;
        else if(ALUControl == 3'b101)
            begin
                if(SrcA < SrcB) ALUResult = 1;
                else ALUResult = 0;
            end
        else ALUResult = {Width{1'bx}};
    end
    assign Zero = (ALUResult == 0) ? 1 : 0;
endmodule

module adder(input [31:0] a, b,
             output [31:0] y);
    assign y = a + b;
endmodule

module extend(input logic [31:7] Instr,
              input logic [1:0] ImmSrc,
              output logic [31:0] ImmExt);
 always_comb
    case(ImmSrc)
        // I−type
        2'b00: ImmExt = {{20{Instr[31]}}, Instr[31:20]};
        // S−type (stores)
        2'b01: ImmExt = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]};
        // B−type (branches)
        2'b10: ImmExt = {{20{Instr[31]}}, Instr[7], Instr[30:25], Instr[11:8], 1'b0};
        // J−type (jal)
        2'b11: ImmExt = {{12{Instr[31]}}, Instr[19:12], Instr[20], Instr[30:21], 1'b0};
        default: ImmExt = 32'bx; // undefined
    endcase
endmodule

module flopr #(parameter WIDTH = 8)
              (input logic clk, reset,
               input logic [WIDTH-1:0] d,
               output logic [WIDTH-1:0] q);
    always_ff @(posedge clk, posedge reset)
        if (reset) q <= 0;
        else q <= d;
endmodule

module flop #(parameter WIDTH = 8)
              (input logic clk, reset,
               input logic [WIDTH-1:0] d,
               output logic [WIDTH-1:0] q);
    always_ff @(negedge clk, posedge reset)
        if (reset) q <= 0;
        else q <= d;
endmodule

module flopenr #(parameter WIDTH = 8)
                (input logic clk, reset, en,
                 input logic [WIDTH-1:0] d,
                 output logic [WIDTH-1:0] q);
    always_ff @(negedge clk, posedge reset)
        if (reset) q <= 0;
        else if (en) q <= d;
endmodule

module mux2 #(parameter WIDTH = 8)
             (input logic [WIDTH-1:0] d0, d1,
              input logic s,
              output logic [WIDTH-1:0] y);
    assign y = s ? d1 : d0;
endmodule

module mux3 #(parameter WIDTH = 8)
             (input logic [WIDTH-1:0] d0, d1, d2,
             input logic [1:0] s,
             output logic [WIDTH-1:0] y);
    assign y = s[1] ? d2 : (s[0] ? d1 : d0);
endmodule