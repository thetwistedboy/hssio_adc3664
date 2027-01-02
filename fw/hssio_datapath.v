module hssio_datapath #(
    parameter HSSIO_WIDTH = 8,
    parameter MAX_CAPTURE_LENGTH = 2048
) (
    input wire aclk,
    input wire aresetn,

    // Data path signals
    input wire hssio_data_valid,
    input wire [HSSIO_WIDTH-1:0] hssio_i0,
    input wire [HSSIO_WIDTH-1:0] hssio_i1,
    input wire [HSSIO_WIDTH-1:0] hssio_q0,
    input wire [HSSIO_WIDTH-1:0] hssio_q1,
    input wire [HSSIO_WIDTH-1:0] hssio_fclk,

    // AXI Stream Master Interface
    output reg [HSSIO_WIDTH*4-1:0] m_axis_tdata,
    output reg m_axis_tvalid,
    input wire m_axis_tready,

    // Control signals (run all through syncronizer)
    input wire run_in,
    input wire [1:0] trigger_mode_in,
    input wire trigger_in,
    input wire [$clog2(MAX_CAPTURE_LENGTH):0] capture_length_in,
    input wire bit_slip_in,

    // Output status signals for monitoring
    output reg busy,
    output wire slip_match
);

// Pack control signals into a single bus for synchronization
localparam CONTROL_WIDTH = $clog2(MAX_CAPTURE_LENGTH) + 6;
wire [CONTROL_WIDTH-1:0]control_data_in = {capture_length_in, bit_slip_in, trigger_in, trigger_mode_in, run_in};

// Unpack synchronized control signals
wire [CONTROL_WIDTH-1:0] control_data;
wire run = control_data[0];
wire trigger_mode = control_data[2:1];
wire trigger = control_data[3];
wire bit_slip = control_data[4];
wire [$clog2(MAX_CAPTURE_LENGTH):0] capture_length = control_data[CONTROL_WIDTH-1:5];

sync_n #(
    .STAGES(2),
    .DATA_WIDTH(CONTROL_WIDTH)
) sync_n_inst0 (
    .clk(aclk),
    .rst_n(aresetn),
    .din(control_data_in),
    .dout(control_data)
);

// Trigger signal logic
// trigger mode == 0
//  single trigger, rising edge of trigger signal makes a single capture, then waits
// trigger mode == 1
//  continuous trigger, rising edge of trigger starts a capture and captures continue until trigger is low
// trigger mode == 2
//  burst trigger, rising edge of trigger starts a capture and captures continue until capture_length is reached

localparam TRIGGER_MODE_SINGLE = 2'b00;
localparam TRIGGER_MODE_CONTINUOUS = 2'b01;
localparam TRIGGER_MODE_BURST = 2'b10;

reg trigger_last;
reg sample_enable;
reg [1:0] trigger_mode_reg;
reg [$clog2(MAX_CAPTURE_LENGTH):0] sample_count;
reg [$clog2(MAX_CAPTURE_LENGTH):0] capture_length_reg;

wire trigger_rising_edge = trigger && !trigger_last;

always @(posedge aclk) begin
    if (!aresetn) begin
        trigger_last <= 0;
        sample_enable <= 0;
        trigger_mode_reg <= TRIGGER_MODE_SINGLE;
        // Reset logic for trigger handling
    end else begin
        trigger_last <= trigger;

        if (trigger_rising_edge) begin
            sample_enable <= 1; // Enable sampling on rising edge of trigger
            capture_length_reg <= capture_length; // Store capture length on trigger
            trigger_mode_reg <= trigger_mode; // Store trigger mode on trigger
            sample_count <= 0; // Reset sample count on trigger
        end else begin
            case (trigger_mode_reg)
                TRIGGER_MODE_SINGLE: begin
                    // Logic for single trigger mode
                    sample_enable <= 0; // Took one sample, disable sampling until next trigger
                end
                TRIGGER_MODE_CONTINUOUS: begin
                    // Logic for continuous trigger mode
                    sample_enable <= trigger; // Enable sampling while trigger is high
                end
                TRIGGER_MODE_BURST: begin
                    // Logic for burst trigger mode
                    if (sample_count < capture_length_reg) begin
                        sample_enable <= 1; // Enable sampling until capture length is reached
                        sample_count <= sample_count + 1;
                    end else begin
                        sample_enable <= 0; // Disable sampling after reaching capture length
                    end
                end
                default: begin
                    sample_enable <= 0; // Default case, disable sampling
                end
            endcase
        end
        
    end
end

// Data path logic, ingest data from hssio inputs
reg [HSSIO_WIDTH*2-1:0] fclk_in;
reg [HSSIO_WIDTH*2-1:0] i0_in;
reg [HSSIO_WIDTH*2-1:0] i1_in;
reg [HSSIO_WIDTH*2-1:0] q0_in;
reg [HSSIO_WIDTH*2-1:0] q1_in;
reg data_in_valid;

always @(posedge aclk) begin
    if (!aresetn) begin
        fclk_in <= 0;
        i0_in <= 0;
        i1_in <= 0;
        q0_in <= 0;
        q1_in <= 0;
        data_in_valid <= 0;
        busy <= 0;
    end else begin
        if(run && sample_enable) begin
            busy <= 1;
            if(hssio_data_valid) begin
                fclk_in[HSSIO_WIDTH-1:0] <= ~hssio_fclk;
                fclk_in[HSSIO_WIDTH*2-1:HSSIO_WIDTH] <= ~fclk_in[HSSIO_WIDTH-1:0];
                i0_in[HSSIO_WIDTH-1:0] <= hssio_i0;
                i0_in[HSSIO_WIDTH*2-1:HSSIO_WIDTH] <= i0_in[HSSIO_WIDTH-1:0];
                i1_in[HSSIO_WIDTH-1:0] <= hssio_i1;
                i1_in[HSSIO_WIDTH*2-1:HSSIO_WIDTH] <= i1_in[HSSIO_WIDTH-1:0];
                q0_in[HSSIO_WIDTH-1:0] <= hssio_q0;
                q0_in[HSSIO_WIDTH*2-1:HSSIO_WIDTH] <= q0_in[HSSIO_WIDTH-1:0];
                q1_in[HSSIO_WIDTH-1:0] <= hssio_q1;
                q1_in[HSSIO_WIDTH*2-1:HSSIO_WIDTH] <= q1_in[HSSIO_WIDTH-1:0];
                data_in_valid <= 1;
            end else begin
                data_in_valid <= 0;
            end
        end else begin
            data_in_valid <= 0;
            busy <= 0;
        end
    end
end

// bit slip logic, align samples out to edges of fclk_in automatically
reg [HSSIO_WIDTH-1:0] i0_slipped;
reg [HSSIO_WIDTH-1:0] i1_slipped;
reg [HSSIO_WIDTH-1:0] q0_slipped;
reg [HSSIO_WIDTH-1:0] q1_slipped;
reg slip_data_valid;

wire [$clog2(HSSIO_WIDTH*2)-1:0] slip_idx;

fclk_framer #(
    .WIDTH(HSSIO_WIDTH*2)
) fclk_framer_inst (
    .data_in(fclk_in),
    .match_found(slip_match),
    .start_idx(slip_idx)
);

always @(posedge aclk) begin
    if (!aresetn) begin
        i0_slipped <= 0;
        i1_slipped <= 0;
        q0_slipped <= 0;
        q1_slipped <= 0;
        slip_data_valid <= 0;
    end else begin
        if (data_in_valid) begin
            slip_data_valid <= 1;
            if(bit_slip && slip_match) begin
                i0_slipped <= i0_in[slip_idx +: HSSIO_WIDTH];
                i1_slipped <= i1_in[slip_idx +: HSSIO_WIDTH];
                q0_slipped <= q0_in[slip_idx +: HSSIO_WIDTH];
                q1_slipped <= q1_in[slip_idx +: HSSIO_WIDTH];
            end else begin
                i0_slipped <= i0_in[HSSIO_WIDTH-1:0];
                i1_slipped <= i1_in[HSSIO_WIDTH-1:0];
                q0_slipped <= q0_in[HSSIO_WIDTH-1:0];
                q1_slipped <= q1_in[HSSIO_WIDTH-1:0];
                slip_data_valid <= 1;
            end
        end else begin
            slip_data_valid <= 0;
        end
    end
end

// AXIS to stream data out
always @(posedge aclk) begin
    if (!aresetn) begin
        m_axis_tdata <= 0;
        m_axis_tvalid <= 0;
    end else begin
        // Example logic to pack data from hssio inputs into m_axis_tdata
        if(slip_data_valid && m_axis_tready) begin
            m_axis_tdata <= {i0_slipped, i1_slipped, q0_slipped, q1_slipped};
            m_axis_tvalid <= 1; // Set valid when data is ready (this is just an example)
        end else begin
            m_axis_tvalid <= 0; // Clear valid when not ready
        end
    end
end
    
endmodule