module toggle_sync #(
    parameter STAGES = 2  // 2 for standard designs, 3 for very high frequencies
) (
    // Source Clock Domain
    input  wire src_clk,
    input  wire src_rst_n,
    input  wire src_pulse,   // Single-cycle pulse in src_clk domain

    // Destination Clock Domain
    input  wire dst_clk,
    input  wire dst_rst_n,
    output wire dst_pulse    // Single-cycle pulse in dst_clk domain
);

    // 1. Source Domain: Toggle flip-flop
    reg src_toggle;

    always @(posedge src_clk or negedge src_rst_n) begin
        if (!src_rst_n) begin
            src_toggle <= 1'b0;
        end else if (src_pulse) begin
            src_toggle <= ~src_toggle;
        end
    end

    // 2. Destination Domain: Multi-FF synchronizer + edge detector
    // ASYNC_REG instructs Vivado to place these FFs in the same slice for high MTBF
    (* ASYNC_REG = "TRUE" *) reg [STAGES-1:0] dst_sync_chain;
    reg dst_toggle_prev;

    always @(posedge dst_clk or negedge dst_rst_n) begin
        if (!dst_rst_n) begin
            dst_sync_chain  <= {STAGES{1'b0}};
            dst_toggle_prev <= 1'b0;
        end else begin
            // Shift the toggling signal into the destination domain
            dst_sync_chain  <= {dst_sync_chain[STAGES-2:0], src_toggle};
            // Delay the synchronized output by 1 cycle for edge detection
            dst_toggle_prev <= dst_sync_chain[STAGES-1];
        end
    end

    // 3. Reconstruct single-cycle pulse on any edge (rising or falling)
    assign dst_pulse = dst_sync_chain[STAGES-1] ^ dst_toggle_prev;

endmodule