module fclk_framer #(
    parameter WIDTH = 20,
    parameter IDX_W = $clog2(WIDTH)
)(
    input  wire [WIDTH-1:0] data_in,
    output wire             match_found,
    output reg  [IDX_W-1:0] start_idx
);

    wire [WIDTH-1:0] match_8_onehot;

    genvar i;
    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : gen_match_8
            assign match_8_onehot[i] =
                ((i <= WIDTH - 8) &&
                 (((data_in >> i) & 8'b11111111) ==
                  8'b11111111));
        end
    endgenerate

    assign match_found = |match_8_onehot;

    integer k;
    always @(*) begin
        start_idx = {IDX_W{1'b0}};
        for (k = 0; k < WIDTH; k = k + 1) begin
            if (match_8_onehot[k]) begin
                start_idx = k[IDX_W-1:0];
            end
        end
    end

endmodule