module alu_dual_multiplier (
    input clk,
    input rst,
    input start,
    input [3:0] sel,                  // CHANGED: Expanded to 4 bits
    input mul_mode,                   // 0 = Booth, 1 = Vedic
    input signed [31:0] a,
    input signed [31:0] b,
    output reg signed [63:0] result,
    output reg done
);
    wire signed [63:0] booth_result;
    wire booth_done;
    wire signed [63:0] vedic_result;

    // Booth Instance (Trigger condition updated for 4-bit sel)
    booth_multiplier booth_inst (
        .clk(clk),
        .rst(rst),
        .start(start && (sel == 4'b0010 && !mul_mode)), 
        .a(a),
        .b(b),
        .result(booth_result),
        .done(booth_done)
    );

    // Vedic Instance
    vedic_mul_32 vedic_inst (
        .a(a),
        .b(b),
        .product(vedic_result)
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            result <= 0;
            done   <= 0;
        end else begin
            case (sel)
                // --- Arithmetic ---
                4'b0000: begin result <= a + b; done <= 1; end
                4'b0001: begin result <= a - b; done <= 1; end
                
                // --- Multiplication ---
                4'b0010: begin
                    if (mul_mode) begin
                        result <= vedic_result;
                        done <= 1;
                    end else if (booth_done) begin
                        result <= booth_result;
                        done <= 1;
                    end else begin
                        done <= 0;
                    end
                end

                // --- Standard Logic ---
                4'b0011: begin result <= {32'b0, (a & b)}; done <= 1; end // AND
                4'b0100: begin result <= {32'b0, (a | b)}; done <= 1; end // OR
                4'b0101: begin result <= {32'b0, (a ^ b)}; done <= 1; end // XOR

                // --- Shifts ---
                4'b0110: begin result <= a <<< 1; done <= 1; end // SLL (Arithmetic Left)
                4'b0111: begin result <= a >>> 1; done <= 1; end // SRA (Arithmetic Right - preserves sign)

                // --- NEW OPERATIONS ---
                
                // 8: SRL (Logical Shift Right - Zero fill)
                // Must cast to $unsigned to ensure logical shift on signed input
                4'b1000: begin result <= {32'b0, ($unsigned(a) >> 1)}; done <= 1; end 

                // 9: ROL (Rotate Left by 1)
                // (Left shift) | (Right shift by 31)
                4'b1001: begin result <= {32'b0, (a << 1) | ($unsigned(a) >> 31)}; done <= 1; end

                // 10: ROR (Rotate Right by 1)
                // (Right shift) | (Left shift by 31)
                4'b1010: begin result <= {32'b0, ($unsigned(a) >> 1) | (a << 31)}; done <= 1; end

                // 11: NAND
                4'b1011: begin result <= {32'b0, ~(a & b)}; done <= 1; end

                // 12: NOR
                4'b1100: begin result <= {32'b0, ~(a | b)}; done <= 1; end

                // 13: XNOR
                4'b1101: begin result <= {32'b0, ~(a ^ b)}; done <= 1; end

                // 14: SLT (Set Less Than) - Standard MIPS comparison
                // Result is 1 if a < b, else 0
                4'b1110: begin result <= (a < b) ? 64'd1 : 64'd0; done <= 1; end

                // 15: ABS (Absolute Value of A)
                4'b1111: begin result <= (a < 0) ? -a : a; done <= 1; end

                default: begin result <= 64'd0; done <= 1; end
            endcase
        end
    end
endmodule

// NOTE: Use the same vedic_mul_32 and booth_multiplier modules from the previous correct code.
module vedic_mul_32 (
    input  wire signed [31:0] a,
    input  wire signed [31:0] b,
    output wire signed [63:0] product
);
    // FIX: Lower halves must be UNSIGNED. Upper halves are SIGNED.
    wire [15:0] a0 = a[15:0];        // Unsigned
    wire signed [15:0] a1 = a[31:16]; // Signed
    wire [15:0] b0 = b[15:0];        // Unsigned
    wire signed [15:0] b1 = b[31:16]; // Signed

    // Intermediate products
    // 1. Unsigned * Unsigned = Unsigned (force signed cast for addition later)
    wire signed [31:0] p0 = $signed(a0 * b0); 
    
    // 2. Signed * Unsigned = Signed. 
    // Note: Must cast unsigned operand to signed by prepending 0 to ensure Verilog handles mixed-sign math correctly
    wire signed [31:0] p1 = a1 * $signed({1'b0, b0});
    wire signed [31:0] p2 = b1 * $signed({1'b0, a0});
    
    // 3. Signed * Signed = Signed
    wire signed [31:0] p3 = a1 * b1;

    // Assemble partial products
    wire signed [63:0] pp0 = {32'b0, p0};              // Zero pad p0
    wire signed [63:0] pp1 = {{16{p1[31]}}, p1, 16'b0}; // Sign extend p1
    wire signed [63:0] pp2 = {{16{p2[31]}}, p2, 16'b0}; // Sign extend p2
    wire signed [63:0] pp3 = {p3, 32'b0};              // p3 at MSB side

    assign product = pp0 + pp1 + pp2 + pp3;
endmodule

module booth_multiplier (
    input clk,
    input rst,
    input start,
    input signed [31:0] a,
    input signed [31:0] b,
    output reg signed [63:0] result,
    output reg done
);
    reg signed [63:0] product;
    reg signed [31:0] multiplicand;
    reg signed [32:0] multiplier; // {b, 1'b0}
    reg [5:0] count;
    reg busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            product <= 0;
            result  <= 0;
            multiplicand <= 0;
            multiplier   <= 0;
            count   <= 0;
            done    <= 0;
            busy    <= 0;
        end else if (start && !busy) begin
            product <= 0;
            multiplicand <= a;
            multiplier   <= {b, 1'b0}; // LSB is dummy bit (index 0)
            count   <= 0;
            done    <= 0;
            busy    <= 1;
        end else if (busy) begin
            // Booth Algorithm Logic check: {current_lsb, previous_lsb}
            // multiplier[1] is the current LSB of the actual number
            // multiplier[0] is the previous bit
            case ({multiplier[1], multiplier[0]})
                2'b01: product <= product + ($signed(multiplicand) <<< count); // Add
                2'b10: product <= product - ($signed(multiplicand) <<< count); // Subtract
                default: product <= product; // 00 or 11: Do nothing
            endcase
            
            multiplier <= multiplier >> 1; 
            count <= count + 1;
            
            if (count == 31) begin // Run for 32 cycles (0 to 31)
                busy <= 0;
                // Final assignment needs to happen on next clock or same if blocking
            end
        end else if (!busy && count == 32) begin
             // Latch result one cycle after finish
             result <= product;
             done <= 1;
             count <= 0; // Reset to stop repeated done signals
        end else begin
            done <= 0;
        end
    end
endmodule
