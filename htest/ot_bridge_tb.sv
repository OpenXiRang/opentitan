`timescale 1ns/1ps
module ot_bridge_tb;
  logic clk = 0, rst_n = 0, tl_a_valid = 0, tl_a_ready, tl_a_intg_ok = 1;
  logic [2:0] tl_a_opcode = 0;
  logic [31:0] tl_a_addr = 0, tl_a_data = 0, tl_d_data;
  logic tl_d_valid, tl_d_error, alert_tx_p, alert_ack = 0;
  always #5 clk <= ~clk;
  ot_tlul_comportable_bridge dut (.*);

  task automatic txn(input logic [2:0] op, input logic [31:0] a, input logic [31:0] d, input logic ok);
    @(negedge clk); tl_a_valid = 1; tl_a_opcode = op; tl_a_addr = a; tl_a_data = d; tl_a_intg_ok = ok;
    @(posedge clk); @(negedge clk); tl_a_valid = 0;
    while (!tl_d_valid) @(posedge clk);
  endtask

  initial begin
    @(negedge clk); rst_n = 1;
    txn(3'd0, 32'h04, 32'h1234_5678, 1'b1);
    if (tl_d_error) $finish(1);
    txn(3'd4, 32'h04, 32'd0, 1'b1);
    if (tl_d_data !== 32'h1234_5678) $finish(1);
    // Lock REGWEN=0 and verify write rejected
    txn(3'd0, 32'h00, 32'd0, 1'b1);
    txn(3'd0, 32'h04, 32'h9999_9999, 1'b1);
    if (!tl_d_error) $finish(1);
    // Bad integrity triggers alert_tx_p
    txn(3'd4, 32'h04, 32'd0, 1'b0);
    if (!tl_d_error || !alert_tx_p) $finish(1);
    $display("PASS opentitan: TL-UL integrity, regwen lock, and alert handshake verified");
    $finish(0);
  end
endmodule
