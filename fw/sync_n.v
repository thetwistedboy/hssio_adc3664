module sync_n #(
    parameter STAGES = 2,
    parameter DATA_WIDTH = 8
) (
    input wire clk,
    input wire rst_n,
    input wire [DATA_WIDTH-1:0] din,
    output reg [DATA_WIDTH-1:0] dout
);

(* ASYNC_REG = "TRUE" *) reg [DATA_WIDTH-1:0] sync_reg [0:STAGES-1];
integer i;
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        dout <= 0;
        for (i = 0; i < STAGES; i = i + 1) begin
            sync_reg[i] <= 0;
        end
    end else begin
        sync_reg[0] <= din;
        for (i = 1; i < STAGES; i = i + 1) begin
            sync_reg[i] <= sync_reg[i-1];
        end
        dout <= sync_reg[STAGES-1];
    end
end

endmodule