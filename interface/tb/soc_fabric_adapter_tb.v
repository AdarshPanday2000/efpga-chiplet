`timescale 1ns/1ps

module soc_fabric_adapter_tb;

    reg clk = 0;
    reg rst = 1;

    reg cfg_start = 0;
    reg [31:0] cfg_data = 0;
    reg cfg_valid = 0;

    wire cfg_done;
    wire cfg_error;

    wire fabric_cfg_we;
    wire [1:0] fabric_cfg_tile;
    wire [23:0] fabric_cfg_data;

    integer passed = 0;

    always #5 clk = ~clk;

    soc_fabric_adapter dut (
        .clk(clk),
        .rst(rst),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .fabric_cfg_we(fabric_cfg_we),
        .fabric_cfg_tile(fabric_cfg_tile),
        .fabric_cfg_data(fabric_cfg_data)
    );

    task start_transaction;
        begin
            @(negedge clk);
            cfg_start = 1'b1;
            @(negedge clk);
            cfg_start = 1'b0;
        end
    endtask

    task send_valid_word;
        input [31:0] word;
        input [1:0] expected_tile;
        input [23:0] expected_payload;
        begin
            cfg_data = word;
            cfg_valid = 1'b1;

            #1;
            if (fabric_cfg_we !== 1'b1)
                $fatal(1, "FAIL: fabric_cfg_we not asserted");

            if (fabric_cfg_tile !== expected_tile)
                $fatal(1, "FAIL: Wrong tile ID");

            if (fabric_cfg_data !== expected_payload)
                $fatal(1, "FAIL: Wrong configuration payload");

            @(posedge clk);
            #1;

            if (cfg_done !== 1'b1 || cfg_error !== 1'b0)
                $fatal(1, "FAIL: Valid transaction status incorrect");

            passed = passed + 1;
            $display("PASS: Tile %0d configuration accepted",
                     expected_tile);

            @(negedge clk);
            cfg_valid = 1'b0;

            @(posedge clk);
            #1;
            if (cfg_done !== 1'b0)
                $fatal(1, "FAIL: cfg_done did not return low");
        end
    endtask

    initial begin
        $dumpfile("interface/results/soc_fabric_adapter.vcd");
        $dumpvars(0, soc_fabric_adapter_tb);

        repeat (2) @(negedge clk);
        rst = 0;

        // Test all four destination tiles.
        start_transaction();
        send_valid_word(32'h00A55AC3, 2'd0, 24'hA55AC3);

        start_transaction();
        send_valid_word(32'h01C12345, 2'd1, 24'hC12345);

        start_transaction();
        send_valid_word(32'h02ABCDEF, 2'd2, 24'hABCDEF);

        start_transaction();
        send_valid_word(32'h03FEDCBA, 2'd3, 24'hFEDCBA);

        // Invalid reserved bits must produce an error.
        start_transaction();

        @(negedge clk);
        cfg_data = 32'h10000001;
        cfg_valid = 1'b1;

        #1;
        if (fabric_cfg_we !== 1'b0)
            $fatal(1, "FAIL: Invalid word reached fabric");

        @(posedge clk);
        #1;
        if (cfg_error !== 1'b1 || cfg_done !== 1'b0)
            $fatal(1, "FAIL: Reserved-bit error not reported");

        passed = passed + 1;
        $display("PASS: Reserved-bit validation");

        @(negedge clk);
        cfg_valid = 1'b0;

        // Data without cfg_start must be rejected.
        @(negedge clk);
        cfg_data = 32'h00123456;
        cfg_valid = 1'b1;

        #1;
        if (fabric_cfg_we !== 1'b0)
            $fatal(1, "FAIL: Unarmed data reached fabric");

        @(posedge clk);
        #1;
        if (cfg_error !== 1'b1)
            $fatal(1, "FAIL: Unarmed transaction not rejected");

        passed = passed + 1;
        $display("PASS: Data without start rejected");

        @(negedge clk);
        cfg_valid = 1'b0;

        $display("------------------------------------");
        $display("ADAPTER TESTS PASSED: %0d", passed);
        $display("ADAPTER TESTS FAILED: 0");
        $display("------------------------------------");

        #10;
        $finish;
    end

    initial begin
        #2000;
        $fatal(1, "FAIL: Adapter test timeout");
    end

endmodule
