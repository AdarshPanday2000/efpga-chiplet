`timescale 1ns/1ps

module efpga_control_regs_tb;

    reg clk = 0;
    reg resetn = 0;
    reg sel = 0;
    reg [31:0] addr = 0;
    reg [3:0] wstrb = 0;
    reg [31:0] wdata = 0;
    wire [31:0] rdata;

    reg cfg_done = 0;
    reg cfg_error = 0;
    wire cfg_start;
    wire [31:0] cfg_data;
    wire cfg_valid;

    integer passed = 0;

    always #5 clk = ~clk;

    efpga_control_regs dut (
        .clk(clk),
        .resetn(resetn),
        .sel(sel),
        .addr(addr),
        .wstrb(wstrb),
        .wdata(wdata),
        .rdata(rdata),
        .cfg_done(cfg_done),
        .cfg_error(cfg_error),
        .cfg_start(cfg_start),
        .cfg_data(cfg_data),
        .cfg_valid(cfg_valid)
    );

    task write_reg;
        input [31:0] address;
        input [31:0] data;
        input [3:0] strobe;
        begin
            @(negedge clk);
            sel = 1;
            addr = address;
            wdata = data;
            wstrb = strobe;
            @(posedge clk);
            #1;
            @(negedge clk);
            sel = 0;
            wstrb = 0;
        end
    endtask

    task check_read;
        input [31:0] address;
        input [31:0] expected;
        begin
            @(negedge clk);
            sel = 1;
            addr = address;
            wstrb = 0;
            #1;
            if (rdata !== expected)
                $fatal(1, "FAIL: Read %h expected %h got %h",
                       address, expected, rdata);
            passed = passed + 1;
            $display("PASS: Register read %h = %h", address, rdata);
            @(negedge clk);
            sel = 0;
        end
    endtask

    initial begin
        $dumpfile("soc/results/efpga_control_regs.vcd");
        $dumpvars(0, efpga_control_regs_tb);
        $display("Starting eFPGA control register tests");

        repeat (2) @(negedge clk);
        resetn = 1;

        // Write CONTROL register and check pulse
        write_reg(32'h10000000, 32'h00000001, 4'b0001);
        if (cfg_start !== 1'b1)
            $fatal(1, "FAIL: cfg_start pulse missing");
        passed = passed + 1;
        $display("PASS: cfg_start asserted");

        @(negedge clk);
        if (cfg_start !== 1'b0)
            $fatal(1, "FAIL: cfg_start did not return low");

        // Write DATA register
        write_reg(32'h10000004, 32'h12345678, 4'b1111);
        if (cfg_valid !== 1'b1 || cfg_data !== 32'h12345678)
            $fatal(1, "FAIL: Configuration data or valid incorrect");
        passed = passed + 1;
        $display("PASS: cfg_data=%h cfg_valid=%b", cfg_data, cfg_valid);

        // Partial byte update
        write_reg(32'h10000004, 32'h000000AA, 4'b0001);
        if (cfg_data !== 32'h123456AA)
            $fatal(1, "FAIL: Byte strobe update incorrect");
        passed = passed + 1;
        $display("PASS: Byte strobe update");

        // Status register
        cfg_done = 1;
        cfg_error = 0;
        check_read(32'h10000008, 32'h00000001);

        cfg_done = 0;
        cfg_error = 1;
        check_read(32'h10000008, 32'h00000002);

        // Reset clears configuration outputs
        @(negedge clk);
        resetn = 0;
        @(posedge clk);
        #1;
        if (cfg_data !== 32'b0 || cfg_valid !== 1'b0 ||
            cfg_start !== 1'b0)
            $fatal(1, "FAIL: Reset did not clear outputs");
        passed = passed + 1;
        $display("PASS: Reset behavior");

        $display("CONTROL REGISTER TESTS PASSED: %0d", passed);
        $finish;
    end

    initial begin
        #2000;
        $fatal(1, "FAIL: Control register test timeout");
    end

endmodule
