`timescale 1ns / 1ps
`default_nettype none
module secure_loader_tb;
    localparam integer WORDS = 4096;
    reg CLK = 0, resetn = 1, in_strobe = 0;
    reg [31:0] in_data = 0;
    reg [27:0] O_top = 0;
    wire [27:0] I_top, T_top, I_gold, oeb_gold, T_gold;
    wire busy, done, reject, cfg_strobe_dbg;

    secure_efpga_top #(.WORDS(WORDS)) dut (
        .CLK(CLK), .resetn(resetn), .in_strobe(in_strobe), .in_data(in_data),
        .I_top(I_top), .T_top(T_top), .O_top(O_top),
        .busy(busy), .done(done), .reject(reject), .cfg_strobe_dbg(cfg_strobe_dbg));

    sequential_16bit_en gold (.clk(CLK), .io_out(I_gold), .io_oeb(oeb_gold), .io_in(O_top));
    assign T_gold = ~oeb_gold;

    always #5 CLK = ~CLK;

    reg [7:0]  bitstream [0:WORDS*4-1];
    reg [31:0] tagw [0:1];
    reg [2047:0] bs_arg, tag_arg, wave_arg;
    integer i, t, strobes = 0, errors = 0;
    always @(posedge CLK) if (cfg_strobe_dbg) strobes <= strobes + 1;

    task run_case(input integer kind);
        reg [31:0] w;
        begin
            resetn = 0; repeat (5) @(posedge CLK); resetn = 1; repeat (5) @(posedge CLK);
            strobes = 0;
            for (i = 0; i < WORDS; i = i + 1) begin
                w = {bitstream[4*i], bitstream[4*i+1], bitstream[4*i+2], bitstream[4*i+3]};
                if (kind == 1 && i == 10) w[3] = ~w[3];
                in_data <= w; in_strobe <= 1; @(posedge CLK); in_strobe <= 0; @(posedge CLK);
            end
            for (i = 0; i < 2; i = i + 1) begin
                w = tagw[i];
                if (kind == 2 && i == 1) w[0] = ~w[0];
                in_data <= w; in_strobe <= 1; @(posedge CLK); in_strobe <= 0; @(posedge CLK);
            end
            t = 0;
            while (!done && !reject && t < 200000) begin @(posedge CLK); t = t + 1; end
            repeat (20) @(posedge CLK);
        end
    endtask

    initial begin
        if ($value$plusargs("output_waveform=%s", wave_arg)) begin
            $dumpfile(wave_arg); $dumpvars(0, secure_loader_tb.dut.loader);
        end
        if (!$value$plusargs("bitstream_hex=%s", bs_arg) || !$value$plusargs("tag_hex=%s", tag_arg)) begin
            $display("Need +bitstream_hex=<file> +tag_hex=<file>"); $fatal;
        end
        $readmemh(bs_arg, bitstream);
        $readmemh(tag_arg, tagw);

        run_case(1);
        if (reject && strobes == 0 && !done) $display("PASS: tampered payload rejected, 0 words reached fabric");
        else begin $display("FAIL: payload tamper (reject=%b done=%b strobes=%0d)", reject, done, strobes); errors = errors + 1; end

        run_case(2);
        if (reject && strobes == 0 && !done) $display("PASS: bad tag rejected, 0 words reached fabric");
        else begin $display("FAIL: tag tamper (reject=%b done=%b strobes=%0d)", reject, done, strobes); errors = errors + 1; end

        run_case(0);
        if (done && !reject && strobes == WORDS) $display("PASS: authentic bitstream accepted, %0d words loaded", strobes);
        else begin $display("FAIL: good case (done=%b reject=%b strobes=%0d)", done, reject, strobes); errors = errors + 1; end

        O_top = 28'b11; repeat (5) @(posedge CLK);
        O_top = 28'b10;
        for (i = 0; i < 100; i = i + 1) begin
            @(negedge CLK);
            if (I_top !== I_gold || T_top !== T_gold) errors = errors + 1;
        end
        if (errors == 0) begin $display("ALL TESTS PASSED"); $finish; end
        else begin $display("%0d ERROR(S)", errors); $fatal; end
    end
endmodule
`resetall
