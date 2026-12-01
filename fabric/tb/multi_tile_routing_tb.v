`timescale 1ns/1ps

module multi_tile_routing_tb;

    reg clk = 0;
    reg rst = 1;
    reg cfg_we = 0;

    reg [1:0] cfg_tile = 0;
    reg [23:0] cfg_data = 0;
    reg [11:0] ext_inputs = 0;

    wire [3:0] tile_outputs;

    reg [7:0] sw_cfg;
    reg [15:0] lut_cfg;
    reg expected;

    integer o, s, p;
    integer passed = 0;
    integer failed = 0;

    always #5 clk = ~clk;

    multi_tile_fabric dut (
        .clk(clk),
        .rst(rst),
        .cfg_we(cfg_we),
        .cfg_tile(cfg_tile),
        .cfg_data(cfg_data),
        .ext_inputs(ext_inputs),
        .tile_outputs(tile_outputs)
    );

    task configure_tile0;
        input [7:0] sw;
        input [15:0] lut;
        begin
            @(negedge clk);
            cfg_tile = 2'b00;
            cfg_data = {sw, lut};
            cfg_we = 1;

            @(negedge clk);
            cfg_we = 0;
            #1;
        end
    endtask

    initial begin

        $dumpfile("fabric/results/multi_tile_routing_waveform.vcd");
        $dumpvars(0, multi_tile_routing_tb);

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        $display("====================================");
        $display("PROGRAMMABLE ROUTING VERIFICATION");
        $display("====================================");

        for (o = 0; o < 4; o = o + 1) begin

            case (o)
                0: lut_cfg = 16'hAAAA;
                1: lut_cfg = 16'hCCCC;
                2: lut_cfg = 16'hF0F0;
                3: lut_cfg = 16'hFF00;
            endcase

            for (s = 0; s < 4; s = s + 1) begin

                sw_cfg = 8'hE4;
                sw_cfg[o*2 +: 2] = s;

                configure_tile0(sw_cfg, lut_cfg);

                for (p = 0; p < 16; p = p + 1) begin

                    @(negedge clk);
                    ext_inputs = p;
                    #1;

                    expected = ext_inputs[s];

                    if (tile_outputs[0] === expected)
                        passed = passed + 1;
                    else begin
                        failed = failed + 1;

                        if (failed <= 10)
                            $display(
                                "FAIL O=%0d S=%0d INPUT=%h GOT=%b EXPECTED=%b",
                                o, s, ext_inputs,
                                tile_outputs[0], expected
                            );
                    end
                end
            end
        end

        $display("------------------------------------");
        $display("TOTAL  : %0d", passed + failed);
        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);
        $display("------------------------------------");

        if (failed == 0)
            $display("RESULT: ALL ROUTING TESTS PASSED");
        else
            $display("RESULT: ROUTING TEST FAILED");

        $finish;
    end

endmodule
