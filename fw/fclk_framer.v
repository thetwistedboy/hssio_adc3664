module fclk_framer #(
    parameter WIDTH = 16,
    parameter IDX_W = $clog2(WIDTH)
)(
    input  wire [WIDTH-1:0] data_in,
    output wire             match_found,
    output reg  [IDX_W-1:0] start_idx
);

    wire [WIDTH-8:0] window_matches;

    // 1. Parallel One-Hot Matchers
    genvar i;
    generate
        for (i = 0; i <= WIDTH - 8; i = i + 1) begin : gen_windows
            assign window_matches[i] = (data_in == ({{(WIDTH-8){1'b0}}, 8'hFF} << i));
        end
    endgenerate

    assign match_found = |window_matches;

    // 2. One-Hot to Binary Index Encoder
    integer k;
    always @(*) begin
        start_idx = {IDX_W{1'b0}};
        for (k = 0; k <= WIDTH - 8; k = k + 1) begin
            if (window_matches[k]) begin
                start_idx = k[IDX_W-1:0];
            end
        end
    end

endmodule