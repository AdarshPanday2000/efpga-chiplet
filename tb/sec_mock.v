`timescale 1ns/1ps
// Stand-in for secure_loader: accepts PKT words with no backpressure, then is
// busy for BUSY_CYC cycles (strobes ignored), then holds done (or
// reject_replay if fail=1) as a level until resetn. Reset is synchronous.
module sec_mock #(parameter PKT = 16, parameter BUSY_CYC = 10) (
  input  wire clk, input wire resetn,
  input  wire in_strobe, input wire [31:0] in_data, input wire fail,
  output wire busy, output wire done, output wire reject,
  output wire reject_tag, output wire reject_replay);
  localparam RX = 0, BUSY = 1, DONE = 2, REJ = 3;
  reg [1:0] st; integer cnt, bc;
  assign busy          = (st == BUSY);
  assign done          = (st == DONE);
  assign reject_replay = (st == REJ);
  assign reject_tag    = 1'b0;
  assign reject        = reject_tag | reject_replay;
  always @(posedge clk) begin
    if (!resetn) begin st <= RX; cnt <= 0; bc <= 0; end
    else case (st)
      RX:   if (in_strobe) begin
              if (cnt == PKT-1) begin cnt <= 0; bc <= 0; st <= BUSY; end
              else cnt <= cnt + 1;
            end
      BUSY: begin
              bc <= bc + 1;
              if (bc == BUSY_CYC-1) st <= fail ? REJ : DONE;
            end
      default: ;
    endcase
  end
endmodule
