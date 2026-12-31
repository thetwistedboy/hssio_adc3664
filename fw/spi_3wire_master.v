module spi_3wire_master #(
    parameter DAT_WIDTH = 8   // Bit width per byte transfer
)(
    input  wire                  clk,
    input  wire                  rst_n,

    // Frame & Byte Transfer Control Interface
    input  wire [15:0]           spi_clk_div,// SCLK = clk / (2 * spi_clk_div); must be >= 1   
    input  wire                  cs_en,      // Hold high to keep cs_n asserted (low) across bytes
    input  wire                  xfer_start, // Pulse high to trigger one 8-bit transfer
    input  wire                  rw,         // 0 = Write, 1 = Read (latched on xfer_start)
    input  wire [DAT_WIDTH-1:0]  data_in,    // Byte to write (when rw == 0)
    output reg  [DAT_WIDTH-1:0]  data_out,   // Byte read back (when rw == 1)
    output reg                   busy,       // High while shifting a byte
    output reg                   done,       // Pulses high for 1 clk when byte finishes

    // 3-Wire SPI Physical Pins
    output reg                   cs_n,       // Active-low Chip Select
    output reg                   sclk,       // SPI Clock (Mode 0: idle low)
    inout  wire                  sdio        // Bidirectional Data (MOSI/MISO)
);

// State Machine States
localparam  IDLE   = 2'd0,
            ACTIVE = 2'd1,
            SHIFT  = 2'd2,
            FINISH = 2'd3;

reg [1:0]  state;
reg [15:0] clk_cnt;
reg [7:0]  bit_cnt;

// Shift register & latched direction
reg [DAT_WIDTH-1:0] data_shift;
reg                 rw_reg;

// Tri-state buffer control: drive SDIO only during SHIFT when writing (rw_reg == 0)
wire sdio_oe = (state == SHIFT) && !rw_reg;
assign sdio  = sdio_oe ? data_shift[DAT_WIDTH-1] : 1'bz;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state      <= IDLE;
        cs_n       <= 1'b1;
        sclk       <= 1'b0;
        busy       <= 1'b0;
        done       <= 1'b0;
        clk_cnt    <= 16'd0;
        bit_cnt    <= 8'd0;
        data_shift <= {DAT_WIDTH{1'b0}};
        data_out   <= {DAT_WIDTH{1'b0}};
        rw_reg     <= 1'b0;
    end else begin
        done <= 1'b0; // Default single-cycle pulse

        case (state)
            IDLE: begin
                cs_n    <= 1'b1;
                sclk    <= 1'b0;
                busy    <= 1'b0;
                clk_cnt <= 16'd0;

                if (cs_en) begin
                    cs_n  <= 1'b0; // Assert cs_n low
                    state <= ACTIVE;
                end
            end

            ACTIVE: begin
                sclk    <= 1'b0;
                busy    <= 1'b0;
                clk_cnt <= 16'd0;

                if (!cs_en) begin
                    // Release cs_n high when cs_en is deasserted
                    cs_n  <= 1'b1;
                    state <= IDLE;
                end else if (xfer_start) begin
                    // Start an 8-bit transfer while keeping cs_n low
                    busy       <= 1'b1;
                    rw_reg     <= rw;
                    data_shift <= data_in;
                    bit_cnt    <= DAT_WIDTH - 1;
                    state      <= SHIFT;
                end
            end

            SHIFT: begin
                if (clk_cnt < spi_clk_div - 1) begin
                    clk_cnt <= clk_cnt + 1'b1;
                end else begin
                    clk_cnt <= 16'd0;
                    sclk    <= ~sclk;

                    if (sclk == 1'b0) begin
                        // Rising edge of SCLK: sample incoming SDIO on reads
                        if (rw_reg) begin
                            data_shift <= {data_shift[DAT_WIDTH-2:0], sdio};
                        end
                    end else begin
                        // Falling edge of SCLK: shift out write data or finish
                        if (bit_cnt == 0) begin
                            state <= FINISH;
                        end else begin
                            if (!rw_reg) begin
                                data_shift <= {data_shift[DAT_WIDTH-2:0], 1'b0};
                            end
                            bit_cnt <= bit_cnt - 1'b1;
                        end
                    end
                end
            end

            FINISH: begin
                if (clk_cnt < spi_clk_div - 1) begin
                    clk_cnt <= clk_cnt + 1'b1;
                end else begin
                    busy <= 1'b0;
                    done <= 1'b1;
                    if (rw_reg) begin
                        data_out <= data_shift;
                    end
                    // Return to ACTIVE so cs_n stays low as long as cs_en is high
                    state <= ACTIVE;
                end
            end

            default: state <= IDLE;
        endcase
    end
end

endmodule
