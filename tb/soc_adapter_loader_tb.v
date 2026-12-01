`timescale 1ns / 1ps
`default_nettype none
// Combined test: SoC register block (bus writes like the CPU) -> chiplet_adapter
// -> real secure_efpga_top (secure_loader + version_check + FABulous fabric).
// Firmware flow: write each word to the data register (0x4), poll status (0x8).
module soc_adapter_loader_tb;
    localparam integer NDATA = 4096, WORDS = 4098, GAP = 2;
    reg CLK = 0, resetn = 1, por_n = 0;
    reg sel = 0; reg [31:0] addr = 0; reg [3:0] wstrb = 0; reg [31:0] wdata = 0;
    wire [31:0] rdata;
    reg [27:0] O_top = 0;
    wire [27:0] I_top, T_top, I_gold, oeb_gold, T_gold;
    wire cfg_start, cfg_valid, cfg_done, cfg_error;
    wire [31:0] cfg_data;
    wire in_strobe; wire [31:0] in_data;
    wire busy, done, reject, reject_tag, reject_replay, cfg_strobe_dbg;

    efpga_control_regs regs (
        .clk(CLK), .resetn(resetn),
        .sel(sel), .addr(addr), .wstrb(wstrb), .wdata(wdata), .rdata(rdata),
        .cfg_done(cfg_done), .cfg_error(cfg_error),
        .cfg_start(cfg_start), .cfg_data(cfg_data), .cfg_valid(cfg_valid));

    chiplet_adapter dut_adapter (
        .clk(CLK), .resetn(resetn),
        .cfg_start(cfg_start), .cfg_valid(cfg_valid), .cfg_data(cfg_data),
        .cfg_done(cfg_done), .cfg_error(cfg_error),
        .in_strobe(in_strobe), .in_data(in_data),
        .sec_busy(busy), .sec_done(done), .sec_reject(reject),
        .sec_reject_tag(reject_tag), .sec_reject_replay(reject_replay));

    secure_efpga_top #(.WORDS(WORDS)) dut (
        .CLK(CLK), .resetn(resetn), .por_n(por_n), .in_strobe(in_strobe), .in_data(in_data),
        .I_top(I_top), .T_top(T_top), .O_top(O_top),
        .busy(busy), .done(done), .reject(reject),
        .reject_tag(reject_tag), .reject_replay(reject_replay), .cfg_strobe_dbg(cfg_strobe_dbg));

    sequential_16bit_en gold (.clk(CLK), .io_out(I_gold), .io_oeb(oeb_gold), .io_in(O_top));
    assign T_gold = ~oeb_gold;

    always #5 CLK = ~CLK;

    reg [7:0]  bitstream [0:NDATA*4-1];
    reg [31:0] tag1 [0:1];
    reg [31:0] tag2 [0:1];
    reg [2047:0] bs_arg, tag1_arg, tag2_arg;
    integer i, t, strobes = 0, errors = 0;
    reg [31:0] st;
    always @(posedge CLK) if (cfg_strobe_dbg) strobes <= strobes + 1;

    // One CPU store to the data register (offset 0x4), then GAP idle cycles
    task bus_write(input [31:0] w);
        begin
            sel <= 1; addr <= 32'h4; wstrb <= 4'hF; wdata <= w;
            @(posedge CLK);
            sel <= 0; wstrb <= 0;
            repeat (GAP) @(posedge CLK);
        end
    endtask

    // One CPU load from the status register (offset 0x8): bit0 done, bit1 error
    task read_status;
        begin
            sel <= 1; addr <= 32'h8; wstrb <= 0;
            @(posedge CLK); #1;
            st = rdata;
            sel <= 0;
            @(posedge CLK);
        end
    endtask

    task load(input integer kind, input [31:0] ver, input integer tagsel);
        reg [31:0] w, t0, t1;
        begin
            resetn = 0; repeat (5) @(posedge CLK); resetn = 1; repeat (5) @(posedge CLK);
            strobes = 0;
            t0 = (tagsel == 1) ? tag1[0] : tag2[0];
            t1 = (tagsel == 1) ? tag1[1] : tag2[1];
            bus_write(ver);
            bus_write(32'd0);
            for (i = 0; i < NDATA; i = i + 1) begin
                w = {bitstream[4*i], bitstream[4*i+1], bitstream[4*i+2], bitstream[4*i+3]};
                if (kind == 1 && i == 10) w[3] = ~w[3];
                bus_write(w);
            end
            bus_write(t0);
            bus_write(t1);
            t = 0; st = 0;
            while (st[1:0] == 2'b00 && t < 100000) begin
                read_status; repeat (5) @(posedge CLK); t = t + 1;
            end
            repeat (20) @(posedge CLK);
            read_status;
        end
    endtask

    task expect_result(input [8*48-1:0] name, input e_done, input e_err, input integer e_str);
        begin
            if (st[0] === e_done && st[1] === e_err && strobes == e_str)
                $display("PASS: %0s", name);
            else begin
                $display("FAIL: %0s (status=%b strobes=%0d)", name, st[1:0], strobes);
                errors = errors + 1;
            end
        end
    endtask

    task check_fabric;
        integer k, e0;
        begin
            e0 = errors;
            repeat (100) @(posedge CLK);
            O_top = 28'b11; repeat (5) @(posedge CLK);
            O_top = 28'b10;
            for (k = 0; k < 100; k = k + 1) begin
                @(negedge CLK);
                if (I_top !== I_gold || T_top !== T_gold) errors = errors + 1;
            end
            O_top = 0;
            if (errors == e0) $display("PASS: configured fabric matches reference design");
            else $display("FAIL: configured fabric differs from reference design");
        end
    endtask

    initial begin
        if (!$value$plusargs("bitstream_hex=%s", bs_arg) ||
            !$value$plusargs("tag1_hex=%s", tag1_arg) ||
            !$value$plusargs("tag2_hex=%s", tag2_arg)) begin
            $display("Need +bitstream_hex= +tag1_hex= +tag2_hex="); $fatal;
        end
        $readmemh(bs_arg, bitstream);
        $readmemh(tag1_arg, tag1);
        $readmemh(tag2_arg, tag2);

        repeat (5) @(posedge CLK); por_n = 1;

        load(1, 1, 1); expect_result("tampered payload -> status error, 0 strobes", 0, 1, 0);
        load(0, 1, 1); expect_result("authentic v1 -> status done, 4096 strobes", 1, 0, NDATA); check_fabric;
        load(0, 1, 1); expect_result("replay of v1 -> status error", 0, 1, 0);
        load(0, 2, 2); expect_result("authentic v2 -> status done, 4096 strobes", 1, 0, NDATA); check_fabric;

        if (errors == 0) $display("PASS: soc_adapter_loader, register block + adapter + real loader + fabric");
        else $display("FAIL: soc_adapter_loader errors=%0d", errors);
        $finish;
    end
endmodule
`resetall
