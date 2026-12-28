module hssio_datapath #(
    parameter DATA_LANE_DESERIALIZE_WIDTH = 8,
    parameter AXIS_DATA_WIDTH = 32
) (
    input wire aclk,
    input wire aresetn,

    // Data path signals
    input wire [DATA_LANE_DESERIALIZE_WIDTH-1:0] hssio_i0,
    input wire [DATA_LANE_DESERIALIZE_WIDTH-1:0] hssio_i1,
    input wire [DATA_LANE_DESERIALIZE_WIDTH-1:0] hssio_q0,
    input wire [DATA_LANE_DESERIALIZE_WIDTH-1:0] hssio_q1,
    input wire [DATA_LANE_DESERIALIZE_WIDTH-1:0] hssio_fclk,

    // AXI Stream Master Interface
    output reg [AXIS_DATA_WIDTH-1:0] m_axis_tdata,
    output reg m_axis_tvalid,
    input wire m_axis_tready,

    // Control signals (run all through syncronizer)
    input wire run_in,
    input wire trigger_mode_in,
    input wire trigger_in,
    input wire [15:0] capture_length_in,
    input wire bit_slip_in
);

// Pack control signals into a single bus for synchronization
wire [19:0]control_data_in = {run_in, trigger_mode_in, trigger_in, capture_length_in, bit_slip_in};

// Unpack synchronized control signals
wire [19:0]control_data;
wire run = control_data[19];
wire trigger_mode = control_data[18];
wire trigger = control_data[17];
wire [15:0]capture_length = control_data[16:1];
wire bit_slip = control_data[0];

sync_n #(
    .STAGES(2),
    .DATA_WIDTH(20)
) sync_n_inst0 (
    .clk(aclk),
    .rst_n(aresetn),
    .din(control_data_in),
    .dout(control_data)
);


// AXIS 
always @(posedge aclk) begin
    if (!aresetn) begin
        m_axis_tdata <= 0;
        m_axis_tvalid <= 0;
    end else begin
        // Example logic to pack data from hssio inputs into m_axis_tdata
        m_axis_tdata <= {hssio_i0, hssio_i1, hssio_q0, hssio_q1}; // Adjust based on AXIS_DATA_WIDTH
        m_axis_tvalid <= 1; // Set valid when data is ready (this is just an example)
    end
end
    
endmodule