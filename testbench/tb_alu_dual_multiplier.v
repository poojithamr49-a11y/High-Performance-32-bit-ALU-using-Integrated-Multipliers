`timescale 1ns / 1ps

module alu_dual_multiplier_tb;

    reg clk;
    reg rst;
    reg start;
    reg [3:0] sel;
    reg mul_mode;
    reg signed [31:0] a;
    reg signed [31:0] b;

    wire signed [63:0] result;
    wire done;

    integer pass_count;
    integer fail_count;

    // DUT ports match the uploaded alu_dual_multiplier module.
    alu_dual_multiplier uut (
        .clk      (clk),
        .rst      (rst),
        .start    (start),
        .sel      (sel),
        .mul_mode (mul_mode),
        .a        (a),
        .b        (b),
        .result   (result),
        .done     (done)
    );

    // 100 MHz clock: 10 ns period.
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Check one-cycle operations after the next active clock edge.
    task run_simple;
        input [3:0] opcode;
        input signed [31:0] operand_a;
        input signed [31:0] operand_b;
        input mode;
        input signed [63:0] expected;
        begin
            @(negedge clk);
            sel      = opcode;
            a        = operand_a;
            b        = operand_b;
            mul_mode = mode;
            start    = 1'b1;

            @(posedge clk);
            #1;

            if (done !== 1'b1) begin
                fail_count = fail_count + 1;
                $display("FAIL sel=%b: done was not asserted", opcode);
            end else if (result !== expected) begin
                fail_count = fail_count + 1;
                $display("FAIL sel=%b: A=%0d B=%0d expected=%0d (0x%h), got=%0d (0x%h)",
                         opcode, operand_a, operand_b, expected, expected, result, result);
            end else begin
                pass_count = pass_count + 1;
                $display("PASS sel=%b: result=%0d (0x%h)", opcode, result, result);
            end

            @(negedge clk);
            start = 1'b0;
        end
    endtask

    // Booth is multi-cycle. Wait for done to go LOW first so a previous
    // operation's asserted done value cannot make this test pass early.
    task run_booth;
        input signed [31:0] operand_a;
        input signed [31:0] operand_b;
        input signed [63:0] expected;
        begin
            @(negedge clk);
            sel      = 4'b0010;
            mul_mode = 1'b0;
            a        = operand_a;
            b        = operand_b;
            start    = 1'b1;

            @(negedge clk);
            start = 1'b0;

            wait (done === 1'b0);
            wait (done === 1'b1);
            #1;

            if (result !== expected) begin
                fail_count = fail_count + 1;
                $display("FAIL Booth: A=%0d B=%0d expected=%0d (0x%h), got=%0d (0x%h)",
                         operand_a, operand_b, expected, expected, result, result);
            end else begin
                pass_count = pass_count + 1;
                $display("PASS Booth: A=%0d B=%0d result=%0d (0x%h)",
                         operand_a, operand_b, result, result);
            end
        end
    endtask

    initial begin
        rst        = 1'b1;
        start      = 1'b0;
        sel        = 4'b0000;
        mul_mode   = 1'b0;
        a          = 32'sd0;
        b          = 32'sd0;
        pass_count = 0;
        fail_count = 0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        $display("\n===== ALU TESTS START =====");

        // 0000: ADD
        run_simple(4'b0000, 32'sd50, -32'sd20, 1'b0, 64'sd30);

        // 0001: SUB
        run_simple(4'b0001, -32'sd123, 32'sd456, 1'b0, -64'sd579);

        // 0010: Booth multiplier (sequential, signed)
        run_booth(-32'sd65536, -32'sd65536, 64'sd4294967296);
        run_booth(-32'sd15, 32'sd8, -64'sd120);
        run_booth(32'sd123, 32'sd45, 64'sd5535);

        // 0010: Vedic multiplier (combinational)
        run_simple(4'b0010, 32'sd15, 32'sd60, 1'b1, 64'sd900);
        run_simple(4'b0010, 32'sd65536, 32'sd65536, 1'b1, 64'sd4294967296);
        run_simple(4'b0010, -32'sd15, 32'sd8, 1'b1, -64'sd120);
        run_simple(4'b0010, -32'sd10, -32'sd5, 1'b1, 64'sd50);

        // 0011: AND
        run_simple(4'b0011, 32'hFFFF00FF, 32'h0000FF00, 1'b0, 64'h0000000000000000);

        // 0100: OR
        run_simple(4'b0100, 32'h0F0F0F0F, 32'hF0F0F0F0, 1'b0, 64'h00000000FFFFFFFF);

        // 0101: XOR
        run_simple(4'b0101, -32'sd1, 32'h55555555, 1'b0, 64'h00000000AAAAAAAA);

        // 0110: SLL by one
        run_simple(4'b0110, 32'sd8, 32'sd0, 1'b0, 64'sd16);

        // 0111: SRA by one
        run_simple(4'b0111, -32'sd16, 32'sd0, 1'b0, -64'sd8);

        // 1000: SRL by one
        run_simple(4'b1000, 32'h80000000, 32'sd0, 1'b0, 64'h0000000040000000);

        // 1001: ROL by one
        run_simple(4'b1001, 32'h80000000, 32'sd0, 1'b0, 64'h0000000000000001);

        // 1010: ROR by one
        run_simple(4'b1010, 32'h00000001, 32'sd0, 1'b0, 64'h0000000080000000);

        // 1011: NAND
        run_simple(4'b1011, 32'h0000FFFF, 32'hFFFFFFFF, 1'b0, 64'h00000000FFFF0000);

        // 1100: NOR
        run_simple(4'b1100, 32'h00000000, 32'h00000000, 1'b0, 64'h00000000FFFFFFFF);

        // 1101: XNOR
        run_simple(4'b1101, 32'hAAAAAAAA, 32'hAAAAAAAA, 1'b0, 64'h00000000FFFFFFFF);

        // 1110: SLT true and false cases
        run_simple(4'b1110, 32'sd10, 32'sd20, 1'b0, 64'd1);
        run_simple(4'b1110, 32'sd20, 32'sd10, 1'b0, 64'd0);

        // 1111: ABS
        run_simple(4'b1111, -32'sd99, 32'sd0, 1'b0, 64'sd99);

        $display("\n===== ALU TESTS FINISHED =====");
        $display("PASS: %0d", pass_count);
        $display("FAIL: %0d", fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED - inspect the messages above");

        $finish;
    end

    // Global timeout prevents a broken done handshake from hanging simulation.
    initial begin
        #100000;
        $display("ERROR: Testbench timeout - check the DUT done handshake.");
        $finish;
    end

endmodule
