`default_nettype none

module hssio_cntrl_axil #(
    parameter S_AXI_DATA_WIDTH = 32,
    parameter S_AXI_ADDR_WIDTH = 8,
    parameter HSSIO_WIDTH = 8
) (
    // AXI Lite Slave Interface
    input  wire					            aclk,
    input  wire					            aresetn,
    
    input  wire					            s_axi_awvalid,
    output wire					            s_axi_awready,
    input  wire	[S_AXI_ADDR_WIDTH-1:0]		s_axi_awaddr,
    input  wire	[2:0]				        s_axi_awprot,
    input  wire					            s_axi_wvalid,
    output wire					            s_axi_wready,
    input  wire	[S_AXI_DATA_WIDTH-1:0]		s_axi_wdata,
    input  wire	[S_AXI_DATA_WIDTH/8-1:0]	s_axi_wstrb,
    
    output wire					            s_axi_bvalid,
    input  wire					            s_axi_bready,
    output wire	[1:0]				        s_axi_bresp,
    
    input  wire					            s_axi_arvalid,
    output wire					            s_axi_arready,
    input  wire	[S_AXI_ADDR_WIDTH-1:0]	    s_axi_araddr,
    input  wire	[2:0]				        s_axi_arprot,
    output wire					            s_axi_rvalid,
    input  wire					            s_axi_rready,
    output wire	[S_AXI_DATA_WIDTH-1:0]	    s_axi_rdata,
    output wire	[1:0]				        s_axi_rresp,
    
    // Control signals for HSSIO datapath
    input wire dp_clk,
    input wire dp_rstn,
    input wire dp_hssio_fifo_empty,
    input wire [HSSIO_WIDTH-1:0] dp_hssio_i0,
    input wire [HSSIO_WIDTH-1:0] dp_hssio_i1,
    input wire [HSSIO_WIDTH-1:0] dp_hssio_q0,
    input wire [HSSIO_WIDTH-1:0] dp_hssio_q1,
    input wire [HSSIO_WIDTH-1:0] dp_hssio_fclk,

    output wire [HSSIO_WIDTH*4-1:0] m_axis_tdata,
    output wire m_axis_tvalid,
    input wire m_axis_tready,
    
    output wire dp_run,
    output wire [1:0]dp_trigger_mode,
    output wire dp_trigger,
    output wire [31:0] dp_capture_length,
    output wire dp_bit_slip,
    input wire  dp_busy,
    input wire  dp_slip_match,

    // 3 wire SPI control signals
    output wire [15:0] spi3w_spi_clk_div,
    output wire        spi3w_cs_en,
    output wire        spi3w_xfer_start,
    output wire        spi3w_rw,
    output wire [7:0]  spi3w_mosi,
    input wire  [7:0]  spi3w_miso,
    input wire         spi3w_busy,
    
    output wire        spi3w_cs_n,
    output wire        spi3w_sclk,
    inout wire         spi3w_sdio,

    // Control signals for HSSIO delay lines
    output wire hssio_en_vtc0,
    output wire hssio_load0,
    output wire [9:0] hssio_delay0_in,
    input  wire [9:0] hssio_delay0_out,
    output wire hssio_en_vtc1,
    output wire hssio_load1,
    output wire [9:0] hssio_delay1_in,
    input  wire [9:0] hssio_delay1_out,
    output wire hssio_en_vtc2,
    output wire hssio_load2,
    output wire [9:0] hssio_delay2_in,
    input  wire [9:0] hssio_delay2_out,
    output wire hssio_en_vtc3,
    output wire hssio_load3,
    output wire [9:0] hssio_delay3_in,
    input  wire [9:0] hssio_delay3_out,
    output wire hssio_en_vtc4,
    output wire hssio_load4,
    output wire [9:0] hssio_delay4_in,
    input  wire [9:0] hssio_delay4_out,
    output wire hssio_en_vtc5,
    output wire hssio_load5,
    output wire [9:0] hssio_delay5_in,
    input  wire [9:0] hssio_delay5_out
    
);

// *************************************************************************
// *************************************************************************
//
// HSSIO Datapath Interface Instantiation
//
// *************************************************************************
// *************************************************************************

// Need to add a synchronizer for the reset

hssio_datapath #(
    .HSSIO_WIDTH(8),
    .MAX_CAPTURE_LENGTH(4096)
) datapath_inst (
    .aclk(dp_clk),
    .aresetn(dp_rstn),

    // Data path signals
    .hssio_data_valid(~dp_hssio_fifo_empty),
    .hssio_i0(dp_hssio_i0),
    .hssio_i1(dp_hssio_i1),
    .hssio_q0(dp_hssio_q0),
    .hssio_q1(dp_hssio_q1),
    .hssio_fclk(dp_hssio_fclk),

    // AXI Stream Master Interface
    .m_axis_tdata(m_axis_tdata),
    .m_axis_tvalid(m_axis_tvalid),
    .m_axis_tready(m_axis_tready),

    // Input control signals
    .run_in(dp_run),
    .trigger_mode_in(dp_trigger_mode),
    .trigger_in(dp_trigger),
    .capture_length_in(dp_capture_length[$clog2(4096)-1:0]),
    .bit_slip_in(dp_bit_slip),

    // Output status signals for monitoring (put these through synchronizer to
    // controller clock domain)
    .busy(dp_busy),
    .slip_match(dp_slip_match)
);


// *************************************************************************
// *************************************************************************
//
// 3 Wire SPI instantiation
//
// *************************************************************************
// *************************************************************************

spi_3wire_master #(
    .DAT_WIDTH(8)
) spi_3wire_master_inst (
    .clk(aclk),
    .rst_n(aresetn),
    .spi_clk_div(spi3w_spi_clk_div),
    .cs_en(spi3w_cs_en),
    .xfer_start(spi3w_xfer_start),
    .rw(spi3w_rw),
    .data_in(spi3w_mosi),
    .data_out(spi3w_miso),
    .busy(spi3w_busy),
    .done(),

    .cs_n(spi3w_cs_n),
    .sclk(spi3w_sclk),
    .sdio(spi3w_sdio)
);

// *************************************************************************
// *************************************************************************
// 
// Axi Lite Slave Interface implementation
// This module will handle the AXI Lite transactions and provide access to
// the internal registers of the AXI Lite Slave Interface.
// 
// *************************************************************************
// *************************************************************************

//----------------------------------------------------------------------
// Register/wire signal declarations
//----------------------------------------------------------------------

localparam	ADDRLSB = $clog2(S_AXI_DATA_WIDTH)-3;

wire i_reset = !aresetn;

wire axil_write_ready;
wire [S_AXI_ADDR_WIDTH-ADDRLSB-1:0]	awskd_addr;

wire [S_AXI_DATA_WIDTH-1:0]	wskd_data;
wire [S_AXI_DATA_WIDTH/8-1:0] wskd_strb;
reg	axil_bvalid;

wire axil_read_ready;
wire [S_AXI_ADDR_WIDTH-ADDRLSB-1:0]	arskd_addr;
reg	[S_AXI_DATA_WIDTH-1:0] axil_read_data;
reg	axil_read_valid;

// AXI Lite registers and ties to ports
reg [31:0] r_ro_id;

// Data path control
reg [31:0] r_run;
reg [31:0] r_trigger_mode;
reg [31:0] r_trigger;
reg [31:0] r_capture_length;
reg [31:0] r_bit_slip;
wire [31:0] r_ro_busy;
wire [31:0] r_ro_slip_match;
assign dp_run = r_run[0];
assign dp_trigger_mode = r_trigger_mode[1:0];
assign dp_trigger = r_trigger[0];
assign dp_capture_length = r_capture_length[31:0];
assign dp_bit_slip = r_bit_slip[0];
// Synchronized return signals from datapath
sync_n #(
    .STAGES(2),
    .DATA_WIDTH(2)
) sync_n_inst1 (
    .clk(aclk),
    .rst_n(aresetn),
    .din({dp_busy, dp_slip_match}),
    .dout({r_ro_busy[0], r_ro_slip_match[0]})
);

// 3 wire SPI control
reg [31:0] r_spi3w_spi_clk_div;
reg [31:0] r_spi3w_cs_en;
reg [31:0] r_spi3w_xfer_start;
reg [31:0] r_spi3w_rw;
reg [31:0] r_spi3w_mosi;
wire [31:0] r_ro_spi3w_miso;
wire [31:0] r_ro_spi3w_busy;
assign spi3w_spi_clk_div = r_spi3w_spi_clk_div[15:0];
assign spi3w_cs_en = r_spi3w_cs_en[0];
assign spi3w_xfer_start = r_spi3w_xfer_start[0];
assign spi3w_rw = r_spi3w_rw[0];
assign spi3w_mosi = r_spi3w_mosi[7:0];
assign r_ro_spi3w_miso = {24'b0, spi3w_miso};
assign r_ro_spi3w_busy = {31'b0, spi3w_busy};

// HSSIO control
reg  [31:0] r_en_vtc0;
reg  [31:0] r_load0;
reg  [31:0] r_delay0_in;
wire [31:0] r_ro_delay0_out;
assign hssio_en_vtc0 = r_en_vtc0[0];
assign hssio_load0 = r_load0[0];
assign hssio_delay0_in = r_delay0_in[9:0];
assign r_ro_delay0_out = {22'b0, hssio_delay0_out};

reg  [31:0] r_en_vtc1;
reg  [31:0] r_load1;
reg  [31:0] r_delay1_in;
wire [31:0] r_ro_delay1_out;
assign hssio_en_vtc1 = r_en_vtc1[0];
assign hssio_load1 = r_load1[0];
assign hssio_delay1_in = r_delay1_in[9:0];
assign r_ro_delay1_out = {22'b0, hssio_delay1_out};

reg  [31:0] r_en_vtc2;
reg  [31:0] r_load2;
reg  [31:0] r_delay2_in;
wire [31:0] r_ro_delay2_out;
assign hssio_en_vtc2 = r_en_vtc2[0];
assign hssio_load2 = r_load2[0];
assign hssio_delay2_in = r_delay2_in[9:0];
assign r_ro_delay2_out = {22'b0, hssio_delay2_out};

reg  [31:0] r_en_vtc3;
reg  [31:0] r_load3;
reg  [31:0] r_delay3_in;
wire [31:0] r_ro_delay3_out;
assign hssio_en_vtc3 = r_en_vtc3[0];
assign hssio_load3 = r_load3[0];
assign hssio_delay3_in = r_delay3_in[9:0];
assign r_ro_delay3_out = {22'b0, hssio_delay3_out};

reg  [31:0] r_en_vtc4;
reg  [31:0] r_load4;
reg  [31:0] r_delay4_in;
wire [31:0] r_ro_delay4_out;
assign hssio_en_vtc4 = r_en_vtc4[0];
assign hssio_load4 = r_load4[0];
assign hssio_delay4_in = r_delay4_in[9:0];
assign r_ro_delay4_out = {22'b0, hssio_delay4_out};

reg  [31:0] r_en_vtc5;
reg  [31:0] r_load5;
reg  [31:0] r_delay5_in;
wire [31:0] r_ro_delay5_out;
assign hssio_en_vtc5 = r_en_vtc5[0];
assign hssio_load5 = r_load5[0];
assign hssio_delay5_in = r_delay5_in[9:0];
assign r_ro_delay5_out = {22'b0, hssio_delay5_out};

////////////////////////////////////////////////////////////////////////
//
// AXI-lite signaling
//
////////////////////////////////////////////////////////////////////////

//----------------------------------------------------------------------
// Write signaling
//----------------------------------------------------------------------

reg	axil_awready;

initial	axil_awready = 1'b0;
always @(posedge aclk) begin
    if (!aresetn)
        axil_awready <= 1'b0;
    else
        axil_awready <= !axil_awready
            && (s_axi_awvalid && s_axi_wvalid)
            && (!s_axi_bvalid || s_axi_bready);
end

assign	s_axi_awready = axil_awready;
assign	s_axi_wready  = axil_awready;

assign 	awskd_addr = s_axi_awaddr[S_AXI_ADDR_WIDTH-1:ADDRLSB];
assign	wskd_data  = s_axi_wdata;
assign	wskd_strb  = s_axi_wstrb;

assign	axil_write_ready = axil_awready;


initial	axil_bvalid = 0;
always @(posedge aclk) begin
    if (i_reset)
        axil_bvalid <= 0;
    else if (axil_write_ready)
        axil_bvalid <= 1;
    else if (s_axi_bready)
        axil_bvalid <= 0;
end

assign	s_axi_bvalid = axil_bvalid;
assign	s_axi_bresp = 2'b00;

//----------------------------------------------------------------------
// Read signaling
//----------------------------------------------------------------------

reg	axil_arready;

always @(*) begin
    axil_arready = !s_axi_rvalid;
end

assign	arskd_addr = s_axi_araddr[S_AXI_ADDR_WIDTH-1:ADDRLSB];
assign	s_axi_arready = axil_arready;
assign	axil_read_ready = (s_axi_arvalid && s_axi_arready);

initial	axil_read_valid = 1'b0;
always @(posedge aclk) begin
    if (i_reset)
        axil_read_valid <= 1'b0;
    else if (axil_read_ready)
        axil_read_valid <= 1'b1;
    else if (s_axi_rready)
        axil_read_valid <= 1'b0;
end

assign	s_axi_rvalid = axil_read_valid;
assign	s_axi_rdata  = axil_read_data;
assign	s_axi_rresp = 2'b00;

////////////////////////////////////////////////////////////////////////
// AXI-lite register logic
////////////////////////////////////////////////////////////////////////

initial r_ro_id = 32'hDEADBEEF;
initial	r_run = 0;
initial	r_trigger_mode = 0;
initial	r_trigger = 0;
initial	r_capture_length = 0;
initial	r_bit_slip = 0;
initial r_spi3w_spi_clk_div = 8;
initial r_spi3w_cs_en = 0;
initial r_spi3w_xfer_start = 0;
initial r_spi3w_rw = 0;
initial r_spi3w_mosi = 0;
initial r_en_vtc0 = 0;
initial r_load0 = 0;
initial r_delay0_in = 0;
initial r_en_vtc1 = 0;
initial r_load1 = 0;
initial r_delay1_in = 0;
initial r_en_vtc2 = 0;
initial r_load2 = 0;
initial r_delay2_in = 0;
initial r_en_vtc3 = 0;
initial r_load3 = 0;
initial r_delay3_in = 0;
initial r_en_vtc4 = 0;
initial r_load4 = 0;
initial r_delay4_in = 0;
initial r_en_vtc5 = 0;
initial r_load5 = 0;
initial r_delay5_in = 0;

always @(posedge aclk) begin
    // Auto clearing for some registers
    r_load0 <= 0;
    r_load1 <= 0;
    r_load2 <= 0;
    r_load3 <= 0;
    r_load4 <= 0;
    r_load5 <= 0;
    r_spi3w_xfer_start <= 0;

    if (i_reset) begin
        r_ro_id <= 32'hDEADBEEF;
        r_run <= 0;
        r_trigger_mode <= 0;
        r_trigger <= 0;
        r_capture_length <= 0;
        r_bit_slip <= 0;
        r_spi3w_spi_clk_div <= 8;
        r_spi3w_cs_en <= 0;
        r_spi3w_xfer_start <= 0;
        r_spi3w_rw <= 0;
        r_spi3w_mosi <= 0;
        r_en_vtc0 <= 0;
        r_load0 <= 0;
        r_delay0_in <= 0;
        r_en_vtc1 <= 0;
        r_load1 <= 0;
        r_delay1_in <= 0;
        r_en_vtc2 <= 0;
        r_load2 <= 0;
        r_delay2_in <= 0;
        r_en_vtc3 <= 0;
        r_load3 <= 0;
        r_delay3_in <= 0;
        r_en_vtc4 <= 0;
        r_load4 <= 0;
        r_delay4_in <= 0;
        r_en_vtc5 <= 0;
        r_load5 <= 0;
        r_delay5_in <= 0;
    end else if (axil_write_ready) begin
        case(awskd_addr)
            6'h00:  ;//r_ro_id <=           apply_wstrb(r_ro_id, wskd_data, wskd_strb);
            6'h01:	r_run <=                apply_wstrb(r_run, wskd_data, wskd_strb);
            6'h02:	r_trigger_mode <=       apply_wstrb(r_trigger_mode, wskd_data, wskd_strb);
            6'h03:	r_trigger <=            apply_wstrb(r_trigger, wskd_data, wskd_strb);
            6'h04:	r_capture_length <=     apply_wstrb(r_capture_length, wskd_data, wskd_strb);
            6'h05:	r_bit_slip <=           apply_wstrb(r_bit_slip, wskd_data, wskd_strb);
            6'h06:	;//r_ro_busy	<=      apply_wstrb(r_ro_busy, wskd_data, wskd_strb);
            6'h07:	;//r_ro_slip_match	<=      apply_wstrb(r_ro_slip_match, wskd_data, wskd_strb);
            6'h08:	r_spi3w_spi_clk_div <=  apply_wstrb(r_spi3w_spi_clk_div, wskd_data, wskd_strb);
            6'h09:	r_spi3w_cs_en <=  apply_wstrb(r_spi3w_cs_en, wskd_data, wskd_strb);
            6'h0A:	r_spi3w_xfer_start <=  apply_wstrb(r_spi3w_xfer_start, wskd_data, wskd_strb);
            6'h0B:	r_spi3w_rw <=  apply_wstrb(r_spi3w_rw, wskd_data, wskd_strb);
            6'h0C:	r_spi3w_mosi <=  apply_wstrb(r_spi3w_mosi, wskd_data, wskd_strb);
            6'h0D:	;//r_ro_spi3w_miso <=  apply_wstrb(r_ro_spi3w_miso, wskd_data, wskd_strb);
            6'h0E:	;//r_ro_spi3w_busy <=  apply_wstrb(r_ro_spi3w_busy, wskd_data, wskd_strb);
            6'h0F:	r_en_vtc0	<=      apply_wstrb(r_en_vtc0, wskd_data, wskd_strb);
            6'h10:	r_load0	<=      apply_wstrb(r_load0, wskd_data, wskd_strb);
            6'h11:	r_delay0_in	<=      apply_wstrb(r_delay0_in, wskd_data, wskd_strb);
            6'h12:	;//r_ro_delay0_out	<=      apply_wstrb(r_ro_delay0_out, wskd_data, wskd_strb);
            6'h13:	r_en_vtc1	<=      apply_wstrb(r_en_vtc1, wskd_data, wskd_strb);
            6'h14:	r_load1	<=      apply_wstrb(r_load1, wskd_data, wskd_strb);
            6'h15:	r_delay1_in	<=      apply_wstrb(r_delay1_in, wskd_data, wskd_strb);
            6'h16:	;//r_ro_delay1_out	<=      apply_wstrb(r_ro_delay1_out, wskd_data, wskd_strb);
            6'h17:	r_en_vtc2	<=      apply_wstrb(r_en_vtc2, wskd_data, wskd_strb);
            6'h18:	r_load2	<=      apply_wstrb(r_load2, wskd_data, wskd_strb);
            6'h19:	r_delay2_in	<=      apply_wstrb(r_delay2_in, wskd_data, wskd_strb);
            6'h1A:	;//r_ro_delay2_out	<=      apply_wstrb(r_ro_delay2_out, wskd_data, wskd_strb);
            6'h1B:	r_en_vtc3	<=      apply_wstrb(r_en_vtc3, wskd_data, wskd_strb);
            6'h1C:	r_load3	<=      apply_wstrb(r_load3, wskd_data, wskd_strb);
            6'h1D:	r_delay3_in	<=      apply_wstrb(r_delay3_in, wskd_data, wskd_strb);
            6'h1E:	;//r_ro_delay3_out	<=      apply_wstrb(r_ro_delay3_out, wskd_data, wskd_strb);
            6'h1F:	r_en_vtc4	<=      apply_wstrb(r_en_vtc4, wskd_data, wskd_strb);
            6'h20:	r_load4	<=      apply_wstrb(r_load4, wskd_data, wskd_strb);
            6'h21:	r_delay4_in	<=      apply_wstrb(r_delay4_in, wskd_data, wskd_strb);
            6'h22:	;//r_ro_delay4_out	<=      apply_wstrb(r_ro_delay4_out, wskd_data, wskd_strb);
            6'h23:	r_en_vtc5	<=      apply_wstrb(r_en_vtc5, wskd_data, wskd_strb);
            6'h24:	r_load5	<=      apply_wstrb(r_load5, wskd_data, wskd_strb);
            6'h25:	r_delay5_in	<=      apply_wstrb(r_delay5_in, wskd_data, wskd_strb);
            6'h26:	;//r_ro_delay5_out	<=      apply_wstrb(r_ro_delay5_out, wskd_data, wskd_strb);
        endcase
    end
end

initial	axil_read_data = 0;
always @(posedge aclk) begin
    if (!aresetn)
        axil_read_data <= 0;
    else if (!s_axi_rvalid || s_axi_rready) begin
        case(arskd_addr)
            6'h00:  axil_read_data  <= r_ro_id;
            6'h01:	axil_read_data	<= r_run;
            6'h02:	axil_read_data	<= r_trigger_mode;
            6'h03:	axil_read_data	<= r_trigger;
            6'h04:	axil_read_data	<= r_capture_length;
            6'h05:	axil_read_data	<= r_bit_slip;
            6'h06:	axil_read_data	<= r_ro_busy;
            6'h07:	axil_read_data	<= r_ro_slip_match;
            6'h08:	axil_read_data	<= r_spi3w_spi_clk_div;
            6'h09:	axil_read_data	<= r_spi3w_cs_en;
            6'h0A:	axil_read_data	<= r_spi3w_xfer_start;
            6'h0B:	axil_read_data	<= r_spi3w_rw;
            6'h0C:	axil_read_data	<= r_spi3w_mosi;
            6'h0D:	axil_read_data	<= r_ro_spi3w_miso;
            6'h0E:	axil_read_data	<= r_ro_spi3w_busy;
            6'h0F:	axil_read_data	<= r_en_vtc0;
            6'h10:	axil_read_data	<= r_load0;
            6'h11:	axil_read_data	<= r_delay0_in;
            6'h12:	axil_read_data	<= r_ro_delay0_out;
            6'h13:	axil_read_data	<= r_en_vtc1;
            6'h14:	axil_read_data	<= r_load1;
            6'h15:	axil_read_data	<= r_delay1_in;
            6'h16:	axil_read_data	<= r_ro_delay1_out;
            6'h17:	axil_read_data	<= r_en_vtc2;
            6'h18:	axil_read_data	<= r_load2;
            6'h19:	axil_read_data	<= r_delay2_in;
            6'h1A:	axil_read_data	<= r_ro_delay2_out;
            6'h1B:	axil_read_data	<= r_en_vtc3;
            6'h1C:	axil_read_data	<= r_load3;
            6'h1D:	axil_read_data	<= r_delay3_in;
            6'h1E:	axil_read_data	<= r_ro_delay3_out;
            6'h1F:	axil_read_data	<= r_en_vtc4;
            6'h20:	axil_read_data	<= r_load4;
            6'h21:	axil_read_data	<= r_delay4_in;
            6'h22:	axil_read_data	<= r_ro_delay4_out;
            6'h23:	axil_read_data	<= r_en_vtc5;
            6'h24:	axil_read_data	<= r_load5;
            6'h25:	axil_read_data	<= r_delay5_in;
            6'h26:	axil_read_data	<= r_ro_delay5_out;
        endcase

        if (!axil_read_ready)
            axil_read_data <= 0;
    end
end

function [S_AXI_DATA_WIDTH-1:0]	apply_wstrb;
    input	[S_AXI_DATA_WIDTH-1:0]		prior_data;
    input	[S_AXI_DATA_WIDTH-1:0]		new_data;
    input	[S_AXI_DATA_WIDTH/8-1:0]	wstrb;

    integer	k;
    for(k=0; k<S_AXI_DATA_WIDTH/8; k=k+1)
    begin
        apply_wstrb[k*8 +: 8]
            = wstrb[k] ? new_data[k*8 +: 8] : prior_data[k*8 +: 8];
    end
endfunction

////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////


    
endmodule