`timescale 1ns/1ps
module ot_tlul_comportable_bridge #(
  parameter int AW = 32,
  parameter int DW = 32
)(
  input  logic          clk,
  input  logic          rst_n,
  input  logic          tl_a_valid,
  output logic          tl_a_ready,
  input  logic [2:0]    tl_a_opcode,
  input  logic [AW-1:0] tl_a_addr,
  input  logic [DW-1:0] tl_a_data,
  input  logic          tl_a_intg_ok,
  output logic          tl_d_valid,
  output logic [DW-1:0] tl_d_data,
  output logic          tl_d_error,
  output logic          alert_tx_p,
  input  logic          alert_ack
);
  logic regwen_q;
  logic [31:0] ctrl_q;
  logic alert_q;

  assign tl_a_ready = 1'b1;
  assign alert_tx_p = alert_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      regwen_q <= 1'b1;
      ctrl_q <= 32'd0;
      alert_q <= 1'b0;
      tl_d_valid <= 1'b0;
      tl_d_data <= 32'd0;
      tl_d_error <= 1'b0;
    end else begin
      tl_d_valid <= 1'b0;
      tl_d_error <= 1'b0;
      if (alert_ack) alert_q <= 1'b0;
      if (tl_a_valid) begin
        tl_d_valid <= 1'b1;
        if (!tl_a_intg_ok) begin
          tl_d_error <= 1'b1;
          alert_q <= 1'b1;
          tl_d_data <= 32'hDEAD_FA17;
        end else if (tl_a_opcode == 3'd0) begin
          // PutFullData: 0x00=REGWEN, 0x04=CTRL (locked when REGWEN==0)
          if (tl_a_addr[7:0] == 8'h00) begin
            regwen_q <= regwen_q & tl_a_data[0];
          end else if (tl_a_addr[7:0] == 8'h04) begin
            if (regwen_q) ctrl_q <= tl_a_data;
            else tl_d_error <= 1'b1;
          end
          tl_d_data <= 32'd0;
        end else begin
          tl_d_data <= (tl_a_addr[7:0] == 8'h00) ? {31'd0, regwen_q} : ctrl_q;
        end
      end
    end
  end
endmodule
