# HSSIO AXI-Lite Controller Usage

This document describes `hssio_cntrl_axil.v`, which implements the
`hssio_cntrl` Verilog module. The module:

- provides a 32-bit AXI-Lite slave interface by default;
- instantiates `hssio_datapath.v` and `spi_3wire_master.v`;
- accepts physical HSSIO samples and produces the AXI Stream datapath output;
- uses AXI-Lite registers to control the instantiated datapath;
- uses AXI-Lite registers to control the instantiated three-wire SPI master;
- exposes the physical three-wire SPI pins;
- exposes enable/load/delay controls for six HSSIO delay lines.

## Integration

The module has these default parameters:

```verilog
parameter S_AXI_DATA_WIDTH = 32,
parameter S_AXI_ADDR_WIDTH = 8,
parameter HSSIO_WIDTH = 8
```

The AXI-Lite data width is expected to be 32 bits. The address width defaults
to 8 bits, which gives a 256-byte address window. The register decoder uses
word addresses, so an AXI-Lite byte address is converted to a word index by
dropping the two low address bits. For the default 32-bit data width:

```text
word_index = byte_address >> 2
```

The source currently decodes word indices `0x00` through `0x26`. The highest
decoded byte address is therefore `0x98` (`0x26 * 4`). Addresses outside the
decoded range are not written and reads return the previous read-data value
because there is no default case in the read `case`.

### Required supporting modules

The source instantiates `hssio_datapath` and `spi_3wire_master`; it also
references `sync_n`.
Include these source files in the project:

- `hssio_datapath.v`
- `spi_3wire_master.v`
- `sync_n.v`

The controller instantiates `hssio_datapath` with:

```verilog
.HSSIO_WIDTH(HSSIO_WIDTH),
.MAX_CAPTURE_LENGTH(4096)
```

The datapath clock is `dp_clk`. The controller synchronizes `aresetn` to
`dp_clk` and passes the resulting internal `dp_rstn` reset to the datapath.
The physical HSSIO inputs
`dp_hssio_i0`, `dp_hssio_i1`, `dp_hssio_q0`, `dp_hssio_q1`, and
`dp_hssio_fclk` are sampled by the instantiated datapath. `dp_hssio_fifo_empty`
is inverted and connected to the datapath `hssio_data_valid` input. The
datapath AXI Stream output is exposed through `m_axis_tdata`,
`m_axis_tvalid`, and `m_axis_tready`.

The AXI-Lite registers directly drive the instantiated datapath control
inputs:

- `r_run[0]` -> `run_in`
- `r_trigger_mode[1:0]` -> `trigger_mode_in`
- `r_trigger[0]` -> `trigger_in`
- `r_capture_length[11:0]` -> `capture_length_in`
- `r_bit_slip[0]` -> `bit_slip_in`

The datapath `busy` and `slip_match` outputs are synchronized to the AXI-Lite
clock with a two-stage `sync_n` before the controller reads them through
`BUSY` and `SLIP_MATCH`. The controller no longer exposes external
`dp_run`, `dp_trigger_mode`, `dp_trigger`, `dp_capture_length`,
`dp_bit_slip`, `dp_busy`, or `dp_slip_match` ports.

The SPI master control is likewise internal to the controller. AXI-Lite
registers directly drive `spi_clk_div`, `cs_en`, `xfer_start`, `rw`, and
`data_in`. The SPI master `data_out` and `busy` outputs feed the read-only
`SPI_MISO` and `SPI_BUSY` registers. The physical pins remain external as
`spi3w_cs_n`, `spi3w_sclk`, and `spi3w_sdio`. The controller no longer
exposes external `spi3w_spi_clk_div`, `spi3w_cs_en`, `spi3w_xfer_start`,
`spi3w_rw`, `spi3w_mosi`, `spi3w_miso`, or `spi3w_busy` ports.

The delay-line inputs/outputs remain external ports. Connect them to the
delay-line IP and physical pins used by the target design.

## AXI-Lite Behavior

- `aresetn` is active-low and resets the controller.
- Writes require both `s_axi_awvalid` and `s_axi_wvalid`.
- Writes use `s_axi_wstrb` byte enables. A byte with a zero strobe retains its
  previous value.
- Write responses are always `OKAY` (`s_axi_bresp = 2'b00`).
- Read responses are always `OKAY` (`s_axi_rresp = 2'b00`).
- Read data is selected from the current `s_axi_araddr` word index at the
  AXI-Lite read handshake.
- Read-only registers ignore writes.
- `r_load0` through `r_load5` are self-clearing: they are set to zero on every
  clock after the AXI-Lite write sampling point.
- `r_spi3w_xfer_start` is also self-clearing.

The AXI-Lite interface is a slave interface. A CPU or AXI-Lite master should
perform normal AXI-Lite transactions and use the byte addresses shown below.

## Register Map

All values are 32-bit words. Byte address is `word offset * 4`.

The `Functionality / notes` column is intentionally available for
project-specific descriptions. Replace any `[FILL IN]` text with the exact
device behavior, timing, or software expectations for the target board.

| Byte address | Word offset | Register | Access | Reset | Functionality / notes |
|---:|---:|---|---|---:|---|
| `0x00` | `0x00` | `ID` | RO | `0xDEADBEEF` | Controller ID register. |
| `0x04` | `0x01` | `RUN` | RW | `0` | Datapath run enable. Bit 0 drives datapath `run_in`. `[FILL IN: enable/start semantics]` |
| `0x08` | `0x02` | `TRIGGER_MODE` | RW | `0` | Bits `[1:0]` drive datapath `trigger_mode_in`. `[FILL IN: intended mode values]` |
| `0x0C` | `0x03` | `TRIGGER` | RW | `0` | Bit 0 drives datapath `trigger_in`. `[FILL IN: trigger pulse/level behavior]` |
| `0x10` | `0x04` | `CAPTURE_LENGTH` | RW | `0` | 32-bit capture length register. The instantiated datapath receives low bits `[11:0]` for its 4096-entry maximum. `[FILL IN: units and valid range]` |
| `0x14` | `0x05` | `BIT_SLIP` | RW | `0` | Bit 0 drives datapath `bit_slip_in`. `[FILL IN: alignment behavior]` |
| `0x18` | `0x06` | `BUSY` | RO | `0` | Bit 0 is synchronized datapath `busy`. `[FILL IN: busy definition]` |
| `0x1C` | `0x07` | `SLIP_MATCH` | RO | `0` | Bit 0 is synchronized datapath `slip_match`. `[FILL IN: match definition]` |
| `0x20` | `0x08` | `SPI_CLK_DIV` | RW | `8` | Bits `[15:0]` drive SPI master `spi_clk_div`. SPI master uses `SCLK = aclk / (2 * divider)` and divider must be at least 1. |
| `0x24` | `0x09` | `SPI_CS_EN` | RW | `0` | Bit 0 drives SPI master `cs_en`. When high, CS remains asserted across transfers. `[FILL IN: CS policy]` |
| `0x28` | `0x0A` | `SPI_XFER_START` | RW/SC | `0` | Bit 0 drives SPI master `xfer_start`; self-clearing on the next clock. Write 1 to request one byte transfer. |
| `0x2C` | `0x0B` | `SPI_RW` | RW | `0` | Bit 0 drives SPI master `rw`. `0` is write, `1` is read. Latched by the SPI master at transfer start. |
| `0x30` | `0x0C` | `SPI_MOSI` | RW | `0` | Bits `[7:0]` drive SPI master `data_in`. `[FILL IN: byte/command format]` |
| `0x34` | `0x0D` | `SPI_MISO` | RO | `0` | Bits `[7:0]` return SPI master `data_out`. |
| `0x38` | `0x0E` | `SPI_BUSY` | RO | `0` | Bit 0 returns SPI master `busy`. |
| `0x3C` | `0x0F` | `EN_VTC0` | RW | `0` | Bit 0 drives `hssio_en_vtc0`. `[FILL IN: delay-line 0 enable semantics]` |
| `0x40` | `0x10` | `LOAD0` | RW/SC | `0` | Bit 0 drives `hssio_load0`; self-clearing. `[FILL IN: delay-line 0 load pulse behavior]` |
| `0x44` | `0x11` | `DELAY0_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay0_in`. `[FILL IN: delay-line 0 units/range]` |
| `0x48` | `0x12` | `DELAY0_OUT` | RO | `0` | Bits `[9:0]` return `hssio_delay0_out`. |
| `0x4C` | `0x13` | `EN_VTC1` | RW | `0` | Bit 0 drives `hssio_en_vtc1`. `[FILL IN: delay-line 1 enable semantics]` |
| `0x50` | `0x14` | `LOAD1` | RW/SC | `0` | Bit 0 drives `hssio_load1`; self-clearing. `[FILL IN: delay-line 1 load pulse behavior]` |
| `0x54` | `0x15` | `DELAY1_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay1_in`. `[FILL IN: delay-line 1 units/range]` |
| `0x58` | `0x16` | `DELAY1_OUT` | RO | `0` | Bits `[9:0]` return `hssio_delay1_out`. |
| `0x5C` | `0x17` | `EN_VTC2` | RW | `0` | Bit 0 drives `hssio_en_vtc2`. `[FILL IN: delay-line 2 enable semantics]` |
| `0x60` | `0x18` | `LOAD2` | RW/SC | `0` | Bit 0 drives `hssio_load2`; self-clearing. `[FILL IN: delay-line 2 load pulse behavior]` |
| `0x64` | `0x19` | `DELAY2_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay2_in`. `[FILL IN: delay-line 2 units/range]` |
| `0x68` | `0x1A` | `DELAY2_OUT` | RO | `0` | Bits `[9:0]` return `hssio_delay2_out`. |
| `0x6C` | `0x1B` | `EN_VTC3` | RW | `0` | Bit 0 drives `hssio_en_vtc3`. `[FILL IN: delay-line 3 enable semantics]` |
| `0x70` | `0x1C` | `LOAD3` | RW/SC | `0` | Bit 0 drives `hssio_load3`; self-clearing. `[FILL IN: delay-line 3 load pulse behavior]` |
| `0x74` | `0x1D` | `DELAY3_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay3_in`. `[FILL IN: delay-line 3 units/range]` |
| `0x78` | `0x1E` | `DELAY3_OUT` | RO | `0` | Bits `[9:0]` return `hssio_delay3_out`. |
| `0x7C` | `0x1F` | `EN_VTC4` | RW | `0` | Bit 0 drives `hssio_en_vtc4`. `[FILL IN: delay-line 4 enable semantics]` |
| `0x80` | `0x20` | `LOAD4` | RW/SC | `0` | Bit 0 drives `hssio_load4`; self-clearing. `[FILL IN: delay-line 4 load pulse behavior]` |
| `0x84` | `0x21` | `DELAY4_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay4_in`. `[FILL IN: delay-line 4 units/range]` |
| `0x88` | `0x22` | `DELAY4_OUT` | RO | `0` | Bits `[9:0]` return `hssio_delay4_out`. |
| `0x8C` | `0x23` | `EN_VTC5` | RW | `0` | Bit 0 drives `hssio_en_vtc5`. `[FILL IN: delay-line 5 enable semantics]` |
| `0x90` | `0x24` | `LOAD5` | RW/SC | `0` | Bit 0 drives `hssio_load5`; self-clearing. `[FILL IN: delay-line 5 load pulse behavior]` |
| `0x94` | `0x25` | `DELAY5_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay5_in`. `[FILL IN: delay-line 5 units/range]` |
| `0x98` | `0x26` | `DELAY5_OUT` | RO | `0` | Bits `[9:0]` return `hssio_delay5_out`. |

### Access notation

- `RW`: readable/writable register.
- `RO`: read-only status register.
- `RW/SC`: readable/writable self-clearing pulse register.

The reset column shows the register's initial value. The reset block explicitly
sets the ID, datapath, SPI, and delay-line registers on `aresetn`; the source
also uses Verilog `initial` assignments for startup initialization. For FPGA
synthesis, verify that the target toolchain supports the `initial`
initialization used by this source.

## Common Usage Sequences

### Configure and start a datapath capture

The instantiated datapath implements the sequence below:

1. Write `RUN` (`0x04`) with bit 0 set.
2. Write `TRIGGER_MODE` (`0x08`) with the desired mode.
3. Write `CAPTURE_LENGTH` (`0x10`) if burst or length-dependent behavior is
   used.
4. Write `BIT_SLIP` (`0x14`) if automatic slip alignment is desired.
5. Write `TRIGGER` (`0x0C`) with bit 0 set to assert the trigger.
6. Clear `TRIGGER` bit 0 when a level-sensitive trigger is used.
7. Poll `BUSY` (`0x18`) and `SLIP_MATCH` (`0x1C`) as required.

The register `TRIGGER_MODE` drives the datapath 2-bit `trigger_mode_in`.
The instantiated datapath uses modes `2'b00` single, `2'b01` continuous, and
`2'b10` burst; mode `2'b11` is not defined by the current datapath source.

### Perform a three-wire SPI write

1. Write `SPI_CLK_DIV` (`0x20`) with the desired divider. Use a value of 1 or
   greater.
2. Write `SPI_RW` (`0x2C`) with `0`.
3. Write `SPI_MOSI` (`0x30`) with the byte to transmit.
4. Write `SPI_CS_EN` (`0x24`) with bit 0 set to assert CS.
5. Write `SPI_XFER_START` (`0x28`) with bit 0 set.
6. Poll `SPI_BUSY` (`0x38`) until it is zero.
7. Clear `SPI_CS_EN` bit 0 to release CS, unless CS should remain asserted
   across additional bytes.

The SPI master latches `rw` and `data_in` on `xfer_start`. A write transfer
drives SDIO while shifting. The `SPI_XFER_START` register self-clears, so software
does not need to clear it explicitly.

### Perform a three-wire SPI read

1. Configure `SPI_CLK_DIV` and assert `SPI_CS_EN`.
2. Write `SPI_RW` (`0x2C`) with `1`.
3. Write `SPI_XFER_START` (`0x28`) with bit 0 set.
4. Wait for `SPI_BUSY` (`0x38`) to clear.
5. Read `SPI_MISO` (`0x34`) for the last received byte.
6. Clear `SPI_CS_EN` when the transaction is complete.

During a read, the SPI master samples SDIO on SCLK rising edges and updates
`SPI_MISO` after the byte completes. The current controller disconnects
`spi_3wire_master`'s `done` output, so there is no AXI-Lite `SPI_DONE`
register.

### Load a delay-line value

For delay line 0, for example:

1. Write `DELAY0_IN` (`0x44`) with the desired value.
2. Write `EN_VTC0` (`0x3C`) as required by the target delay-line hardware.
3. Write `LOAD0` (`0x40`) with bit 0 set.
4. Read `DELAY0_OUT` (`0x48`) to observe the delay-line output.

Repeat the sequence for delay lines 1 through 5 by using the matching
register addresses.

## Source Limitations and Project-specific Fill-in

- The address decoder uses 6-bit word indices and currently decodes only
  `0x00` through `0x26`.
- The read `case` has no default. An invalid read may retain the previous
  `axil_read_data`.
- The controller always returns `OKAY`; it does not generate `SLVERR` or
  `DECERR`.
- `s_axi_awprot` and `s_axi_arprot` are accepted but not used.
- The SPI master uses one 8-bit transfer per `xfer_start` pulse.
- `HSSIO_WIDTH` values below 4 cannot contain the 8-bit `11111111`
  frame-clock sequence. `fclk_in` is `HSSIO_WIDTH*2` bits, so widths 1-3
  produce 2-, 4-, or 6-bit frame-clock windows that cannot match. Frame
  matching remains false for those parameter values.
- The controller's reset behavior for `initial`-initialized registers depends
  on target toolchain support.

Replace every `[FILL IN]` entry in the register map with the target-specific
meaning. Also add the following project-specific details when known:

- valid trigger modes and trigger pulse requirements;
- capture-length units and maximum supported length;
- datapath run/stop and busy semantics;
- slip-match criteria and bit-slip alignment behavior;
- ADC register/command byte formats for SPI;
- CS timing and multi-byte SPI transaction policy;
- delay-line units, valid ranges, enable/load timing, and calibration method;
- physical pin and clock-domain connections.
