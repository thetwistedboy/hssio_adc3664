`default_nettype none

module hssio_cntrl #(
    parameter S_AXI_DATA_WIDTH = 32,
    parameter S_AXI_ADDR_WIDTH = 8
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
    output wire run,
    output wire trigger_mode,
    output wire trigger,
    output wire [$clog2(2048)-1:0] capture_length,
    output wire bit_slip,
    input wire busy,
    input wire slip_match,

    // Control signals for HSSIO delay lines
    output wire en_vtc0,
    output wire load0,
    output wire [10:0] delay0_in,
    input  wire [10:0] ro_delay0_out,
    output wire en_vtc1,
    output wire load1,
    output wire [10:0] delay1_in,
    input  wire [10:0] ro_delay1_out,
    output wire en_vtc2,
    output wire load2,
    output wire [10:0] delay2_in,
    input  wire [10:0] ro_delay2_out,
    output wire en_vtc3,
    output wire load3,
    output wire [10:0] delay3_in,
    input  wire [10:0] ro_delay3_out,
    output wire en_vtc4,
    output wire load4,
    output wire [10:0] delay4_in,
    input  wire [10:0] ro_delay4_out,
    output wire en_vtc5,
    output wire load5,
    output wire [10:0] delay5_in,
    input  wire [10:0] ro_delay5_out
    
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
// Data path control
reg [31:0] r_run;
reg [31:0] r_trigger_mode;
reg [31:0] r_trigger;
reg [31:0] r_capture_length;
reg [31:0] r_bit_slip;
wire [31:0] r_ro_busy;
wire [31:0] r_ro_slip_match;
assign run = r_run[0];
assign trigger_mode = r_trigger_mode[1:0];
assign trigger = r_trigger[0];
assign capture_length = r_capture_length[31:0];
assign bit_slip = r_bit_slip[0];
assign r_ro_busy = {31'b0, busy};
assign r_ro_slip_match = {31'b0, slip_match};

// HSSIO control
reg  [31:0] r_en_vtc0;
reg  [31:0] r_load0;
reg  [31:0] r_delay0_in;
wire [31:0] r_ro_delay0_out;
assign en_vtc0 = r_en_vtc0[0];
assign load0 = r_load0[0];
assign delay0_in = r_delay0_in[9:0];
assign r_ro_delay0_out = {22'b0, ro_delay0_out};

reg  [31:0] r_en_vtc1;
reg  [31:0] r_load1;
reg  [31:0] r_delay1_in;
wire [31:0] r_ro_delay1_out;
assign en_vtc1 = r_en_vtc1[0];
assign load1 = r_load1[0];
assign delay1_in = r_delay1_in[9:0];
assign r_ro_delay1_out = {22'b0, ro_delay1_out};

reg  [31:0] r_en_vtc2;
reg  [31:0] r_load2;
reg  [31:0] r_delay2_in;
wire [31:0] r_ro_delay2_out;
assign en_vtc2 = r_en_vtc2[0];
assign load2 = r_load2[0];
assign delay2_in = r_delay2_in[9:0];
assign r_ro_delay2_out = {22'b0, ro_delay2_out};

reg  [31:0] r_en_vtc3;
reg  [31:0] r_load3;
reg  [31:0] r_delay3_in;
wire [31:0] r_ro_delay3_out;
assign en_vtc3 = r_en_vtc3[0];
assign load3 = r_load3[0];
assign delay3_in = r_delay3_in[9:0];
assign r_ro_delay3_out = {22'b0, ro_delay3_out};

reg  [31:0] r_en_vtc4;
reg  [31:0] r_load4;
reg  [31:0] r_delay4_in;
wire [31:0] r_ro_delay4_out;
assign en_vtc4 = r_en_vtc4[0];
assign load4 = r_load4[0];
assign delay4_in = r_delay4_in[9:0];
assign r_ro_delay4_out = {22'b0, ro_delay4_out};

reg  [31:0] r_en_vtc5;
reg  [31:0] r_load5;
reg  [31:0] r_delay5_in;
wire [31:0] r_ro_delay5_out;
assign en_vtc5 = r_en_vtc5[0];
assign load5 = r_load5[0];
assign delay5_in = r_delay5_in[9:0];
assign r_ro_delay5_out = {22'b0, ro_delay5_out};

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

initial	r_run = 0;
initial	r_trigger_mode = 0;
initial	r_trigger = 0;
initial	r_capture_length = 0;
initial	r_bit_slip = 0;
always @(posedge aclk) begin
    // Auto clearing for some registers
    r_load0 <= 0;
    r_load1 <= 0;
    r_load2 <= 0;
    r_load3 <= 0;
    r_load4 <= 0;
    r_load5 <= 0;

    if (i_reset) begin
        r_run <= 0;
        r_trigger_mode <= 0;
        r_trigger <= 0;
        r_capture_length <= 0;
        r_bit_slip <= 0;
    end else if (axil_write_ready) begin
        case(awskd_addr)
            6'h00:	r_run <=                apply_wstrb(r_run, wskd_data, wskd_strb);
            6'h01:	r_trigger_mode <=       apply_wstrb(r_trigger_mode, wskd_data, wskd_strb);
            6'h02:	r_trigger <=            apply_wstrb(r_trigger, wskd_data, wskd_strb);
            6'h03:	r_capture_length <=     apply_wstrb(r_capture_length, wskd_data, wskd_strb);
            6'h04:	r_bit_slip <=           apply_wstrb(r_bit_slip, wskd_data, wskd_strb);
            6'h05:	;//r_ro_busy	<=      apply_wstrb(r_ro_busy, wskd_data, wskd_strb);
            6'h06:	;//r_ro_slip_match	<=      apply_wstrb(r_ro_slip_match, wskd_data, wskd_strb);
            6'h07:	r_en_vtc0	<=      apply_wstrb(r_en_vtc0, wskd_data, wskd_strb);
            6'h08:	r_load0	<=      apply_wstrb(r_load0, wskd_data, wskd_strb);
            6'h09:	r_delay0_in	<=      apply_wstrb(r_delay0_in, wskd_data, wskd_strb);
            6'h0A:	;//r_ro_delay0_out	<=      apply_wstrb(r_ro_delay0_out, wskd_data, wskd_strb);
            6'h0B:	r_en_vtc1	<=      apply_wstrb(r_en_vtc1, wskd_data, wskd_strb);
            6'h0C:	r_load1	<=      apply_wstrb(r_load1, wskd_data, wskd_strb);
            6'h0D:	r_delay1_in	<=      apply_wstrb(r_delay1_in, wskd_data, wskd_strb);
            6'h0E:	;//r_ro_delay1_out	<=      apply_wstrb(r_ro_delay1_out, wskd_data, wskd_strb);
            6'h0F:	r_en_vtc2	<=      apply_wstrb(r_en_vtc2, wskd_data, wskd_strb);
            6'h10:	r_load2	<=      apply_wstrb(r_load2, wskd_data, wskd_strb);
            6'h11:	r_delay2_in	<=      apply_wstrb(r_delay2_in, wskd_data, wskd_strb);
            6'h12:	;//r_ro_delay2_out	<=      apply_wstrb(r_ro_delay2_out, wskd_data, wskd_strb);
            6'h13:	r_en_vtc3	<=      apply_wstrb(r_en_vtc3, wskd_data, wskd_strb);
            6'h14:	r_load3	<=      apply_wstrb(r_load3, wskd_data, wskd_strb);
            6'h15:	r_delay3_in	<=      apply_wstrb(r_delay3_in, wskd_data, wskd_strb);
            6'h16:	;//r_ro_delay3_out	<=      apply_wstrb(r_ro_delay3_out, wskd_data, wskd_strb);
            6'h17:	r_en_vtc4	<=      apply_wstrb(r_en_vtc4, wskd_data, wskd_strb);
            6'h18:	r_load4	<=      apply_wstrb(r_load4, wskd_data, wskd_strb);
            6'h19:	r_delay4_in	<=      apply_wstrb(r_delay4_in, wskd_data, wskd_strb);
            6'h1A:	;//r_ro_delay4_out	<=      apply_wstrb(r_ro_delay4_out, wskd_data, wskd_strb);
            6'h1B:	r_en_vtc5	<=      apply_wstrb(r_en_vtc5, wskd_data, wskd_strb);
            6'h1C:	r_load5	<=      apply_wstrb(r_load5, wskd_data, wskd_strb);
            6'h1D:	r_delay5_in	<=      apply_wstrb(r_delay5_in, wskd_data, wskd_strb);
            6'h1E:	;//r_ro_delay5_out	<=      apply_wstrb(r_ro_delay5_out, wskd_data, wskd_strb);

        endcase
    end
end

initial	axil_read_data = 0;
always @(posedge aclk) begin
    if (!aresetn)
        axil_read_data <= 0;
    else if (!s_axi_rvalid || s_axi_rready) begin
        case(arskd_addr)
            6'h00:	axil_read_data	<= r_run;
            6'h01:	axil_read_data	<= r_trigger_mode;
            6'h02:	axil_read_data	<= r_trigger;
            6'h03:	axil_read_data	<= r_capture_length;
            6'h04:	axil_read_data	<= r_bit_slip;
            6'h05:	axil_read_data	<= r_ro_busy;
            6'h06:	axil_read_data	<= r_ro_slip_match;
            6'h07:	axil_read_data	<= r_en_vtc0;
            6'h08:	axil_read_data	<= r_load0;
            6'h09:	axil_read_data	<= r_delay0_in;
            6'h0A:	axil_read_data	<= r_ro_delay0_out;
            6'h0B:	axil_read_data	<= r_en_vtc1;
            6'h0C:	axil_read_data	<= r_load1;
            6'h0D:	axil_read_data	<= r_delay1_in;
            6'h0E:	axil_read_data	<= r_ro_delay1_out;
            6'h0F:	axil_read_data	<= r_en_vtc2;
            6'h10:	axil_read_data	<= r_load2;
            6'h11:	axil_read_data	<= r_delay2_in;
            6'h12:	axil_read_data	<= r_ro_delay2_out;
            6'h13:	axil_read_data	<= r_en_vtc3;
            6'h14:	axil_read_data	<= r_load3;
            6'h15:	axil_read_data	<= r_delay3_in;
            6'h16:	axil_read_data	<= r_ro_delay3_out;
            6'h17:	axil_read_data	<= r_en_vtc4;
            6'h18:	axil_read_data	<= r_load4;
            6'h19:	axil_read_data	<= r_delay4_in;
            6'h1A:	axil_read_data	<= r_ro_delay4_out;
            6'h1B:	axil_read_data	<= r_en_vtc5;
            6'h1C:	axil_read_data	<= r_load5;
            6'h1D:	axil_read_data	<= r_delay5_in;
            6'h1E:	axil_read_data	<= r_ro_delay5_out;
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