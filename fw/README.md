# HSSIO AXI-Lite Controller Usage

This document describes `hssio_cntrl_axil.v`, which implements the
`hssio_cntrl` Verilog module. The module:

- provides a 32-bit AXI-Lite slave interface by default;
- instantiates `spi_3wire_master.v`;
- exposes HSSIO datapath control/status signals;
- exposes SPI clock/divider, CS, transfer, direction, MOSI, and MISO controls;
- exposes enable/load/delay controls for six HSSIO delay lines.

## Integration

The module has these default parameters:

```verilog
parameter S_AXI_DATA_WIDTH = 32,
parameter S_AXI_ADDR_WIDTH = 8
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

The source instantiates `spi_3wire_master`; it also references `sync_n`.
Include these source files in the project:

- `spi_3wire_master.v`
- `sync_n.v`

The datapath and delay-line inputs/outputs are external ports. Connect them to
the HSSIO datapath, delay-line IP, and physical pins used by the target design.

## AXI-Lite Behavior

- `aresetn` is active-low and resets the controller.
- Writes require both `s_axi_awvalid` and `s_axi_wvalid`.
- Writes use `s_axi_wstrb` byte enables. A byte with a zero strobe retains its
  previous value.
- Write responses are always `OKAY` (`s_axi_bresp = 2'b00`).
- Read responses are always `OKAY` (`s_axi_rresp = 2'b00`).
- A read address is latched through the AXI-Lite read handshake.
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
| `0x00` | `0x00` | `RUN` | RW | `0` | Datapath run enable. Bit 0 drives `dp_run`. `[FILL IN: enable/start semantics]` |
| `0x04` | `0x01` | `TRIGGER_MODE` | RW | `0` | Bits `[1:0]` are stored, but `dp_trigger_mode` is a 1-bit output, so only bit 0 is effective in the current source. `[FILL IN: intended mode values]` |
| `0x08` | `0x02` | `TRIGGER` | RW | `0` | Bit 0 drives `dp_trigger`. `[FILL IN: trigger pulse/level behavior]` |
| `0x0C` | `0x03` | `CAPTURE_LENGTH` | RW | `0` | 32-bit capture length register; drives `dp_capture_length`. Downstream port width may truncate it. `[FILL IN: units and valid range]` |
| `0x10` | `0x04` | `BIT_SLIP` | RW | `0` | Bit 0 drives `dp_bit_slip`. `[FILL IN: alignment behavior]` |
| `0x14` | `0x05` | `BUSY` | RO | `0` | Bit 0 is synchronized `dp_busy`. `[FILL IN: busy definition]` |
| `0x18` | `0x06` | `SLIP_MATCH` | RO | `0` | Bit 0 is synchronized `dp_slip_match`. `[FILL IN: match definition]` |
| `0x1C` | `0x07` | `SPI_CLK_DIV` | RW | `8` | Bits `[15:0]` drive `spi3w_spi_clk_div`. SPI master uses `SCLK = aclk / (2 * divider)` and divider must be at least 1. |
| `0x20` | `0x08` | `SPI_CS_EN` | RW | `0` | Bit 0 drives `spi3w_cs_en`. When high, CS remains asserted across transfers. `[FILL IN: CS policy]` |
| `0x24` | `0x09` | `SPI_XFER_START` | RW/SC | `0` | Bit 0 drives `spi3w_xfer_start`; self-clearing on the next clock. Write 1 to request one byte transfer. |
| `0x28` | `0x0A` | `SPI_RW` | RW | `0` | Bit 0 drives `spi3w_rw`. `0` is write, `1` is read. Latched by the SPI master at transfer start. |
| `0x2C` | `0x0B` | `SPI_MOSI` | RW | `0` | Bits `[7:0]` drive write data `spi3w_mosi`. `[FILL IN: byte/command format]` |
| `0x30` | `0x0C` | `SPI_MISO` | RO | `0` | Bits `[7:0]` return last read byte `spi3w_miso`. |
| `0x34` | `0x0D` | `SPI_BUSY` | RO | `0` | Bit 0 returns `spi3w_busy`. |
| `0x38` | `0x0E` | `SPI_DONE` | RO | `0` | Bit 0 returns `spi3w_done`, a one-clock transfer-complete pulse. |
| `0x3C` | `0x0F` | `EN_VTC0` | RW | `0` | Bit 0 drives `hssio_en_vtc0`. `[FILL IN: delay-line 0 enable semantics]` |
| `0x40` | `0x10` | `LOAD0` | RW/SC | `0` | Bit 0 drives `hssio_load0`; self-clearing. `[FILL IN: delay-line 0 load pulse behavior]` |
| `0x44` | `0x11` | `DELAY0_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay0_in`. `[FILL IN: delay-line 0 units/range]` |
| `0x48` | `0x12` | `DELAY0_OUT` | RO | `0` | Bits `[10:0]` return `hssio_delay0_out`. |
| `0x4C` | `0x13` | `EN_VTC1` | RW | `0` | Bit 0 drives `hssio_en_vtc1`. `[FILL IN: delay-line 1 enable semantics]` |
| `0x50` | `0x14` | `LOAD1` | RW/SC | `0` | Bit 0 drives `hssio_load1`; self-clearing. `[FILL IN: delay-line 1 load pulse behavior]` |
| `0x54` | `0x15` | `DELAY1_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay1_in`. `[FILL IN: delay-line 1 units/range]` |
| `0x58` | `0x16` | `DELAY1_OUT` | RO | `0` | Bits `[10:0]` return `hssio_delay1_out`. |
| `0x5C` | `0x17` | `EN_VTC2` | RW | `0` | Bit 0 drives `hssio_en_vtc2`. `[FILL IN: delay-line 2 enable semantics]` |
| `0x60` | `0x18` | `LOAD2` | RW/SC | `0` | Bit 0 drives `hssio_load2`; self-clearing. `[FILL IN: delay-line 2 load pulse behavior]` |
| `0x64` | `0x19` | `DELAY2_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay2_in`. `[FILL IN: delay-line 2 units/range]` |
| `0x68` | `0x1A` | `DELAY2_OUT` | RO | `0` | Bits `[10:0]` return `hssio_delay2_out`. |
| `0x6C` | `0x1B` | `EN_VTC3` | RW | `0` | Bit 0 drives `hssio_en_vtc3`. `[FILL IN: delay-line 3 enable semantics]` |
| `0x70` | `0x1C` | `LOAD3` | RW/SC | `0` | Bit 0 drives `hssio_load3`; self-clearing. `[FILL IN: delay-line 3 load pulse behavior]` |
| `0x74` | `0x1D` | `DELAY3_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay3_in`. `[FILL IN: delay-line 3 units/range]` |
| `0x78` | `0x1E` | `DELAY3_OUT` | RO | `0` | Bits `[10:0]` return `hssio_delay3_out`. |
| `0x7C` | `0x1F` | `EN_VTC4` | RW | `0` | Bit 0 drives `hssio_en_vtc4`. `[FILL IN: delay-line 4 enable semantics]` |
| `0x80` | `0x20` | `LOAD4` | RW/SC | `0` | Bit 0 drives `hssio_load4`; self-clearing. `[FILL IN: delay-line 4 load pulse behavior]` |
| `0x84` | `0x21` | `DELAY4_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay4_in`. `[FILL IN: delay-line 4 units/range]` |
| `0x88` | `0x22` | `DELAY4_OUT` | RO | `0` | Bits `[10:0]` return `hssio_delay4_out`. |
| `0x8C` | `0x23` | `EN_VTC5` | RW | `0` | Bit 0 drives `hssio_en_vtc5`. `[FILL IN: delay-line 5 enable semantics]` |
| `0x90` | `0x24` | `LOAD5` | RW/SC | `0` | Bit 0 drives `hssio_load5`; self-clearing. `[FILL IN: delay-line 5 load pulse behavior]` |
| `0x94` | `0x25` | `DELAY5_IN` | RW | `0` | Bits `[9:0]` drive `hssio_delay5_in`. `[FILL IN: delay-line 5 units/range]` |
| `0x98` | `0x26` | `DELAY5_OUT` | RO | `0` | Bits `[10:0]` return `hssio_delay5_out`. |

### Access notation

- `RW`: readable/writable register.
- `RO`: read-only status register.
- `RW/SC`: readable/writable self-clearing pulse register.

The reset column shows the register's initial value. The reset logic only
explicitly resets the datapath registers on `aresetn`; most other registers use
Verilog `initial` assignments. `DELAY5_IN` now has an `initial` assignment to
zero. For FPGA synthesis, verify that the target toolchain supports the
`initial` initialization used by this source.

## Common Usage Sequences

### Configure and start a datapath capture

The exact trigger semantics depend on the connected datapath implementation,
but the controller exposes the following sequence:

1. Write `RUN` (`0x00`) with bit 0 set.
2. Write `TRIGGER_MODE` (`0x04`) with the desired mode.
3. Write `CAPTURE_LENGTH` (`0x0C`) if burst or length-dependent behavior is
   used.
4. Write `BIT_SLIP` (`0x10`) if automatic slip alignment is desired.
5. Write `TRIGGER` (`0x08`) with bit 0 set to assert the trigger.
6. Clear `TRIGGER` bit 0 when a level-sensitive trigger is used.
7. Poll `BUSY` (`0x14`) and `SLIP_MATCH` (`0x18`) as required.

The current controller output `dp_trigger_mode` is 1 bit. The connected
datapath implementation may therefore support only the modes represented by
bit 0. If a two-bit trigger mode is required, widen `dp_trigger_mode` in the
controller and its downstream connections.

### Perform a three-wire SPI write

1. Write `SPI_CLK_DIV` (`0x1C`) with the desired divider. Use a value of 1 or
   greater.
2. Write `SPI_RW` (`0x28`) with `0`.
3. Write `SPI_MOSI` (`0x2C`) with the byte to transmit.
4. Write `SPI_CS_EN` (`0x20`) with bit 0 set to assert CS.
5. Write `SPI_XFER_START` (`0x24`) with bit 0 set.
6. Poll `SPI_BUSY` (`0x34`) until it is zero.
7. Poll `SPI_DONE` (`0x38`) for the one-clock completion pulse.
8. Clear `SPI_CS_EN` bit 0 to release CS, unless CS should remain asserted
   across additional bytes.

The SPI master latches `rw` and `data_in` on `xfer_start`. A write transfer
drives SDIO while shifting. The `SPI_XFER_START` register self-clears, so software
does not need to clear it explicitly.

### Perform a three-wire SPI read

1. Configure `SPI_CLK_DIV` and assert `SPI_CS_EN`.
2. Write `SPI_RW` (`0x28`) with `1`.
3. Write `SPI_XFER_START` (`0x24`) with bit 0 set.
4. Wait for `SPI_BUSY` to clear and/or observe `SPI_DONE`.
5. Read `SPI_MISO` (`0x30`) for the last received byte.
6. Clear `SPI_CS_EN` when the transaction is complete.

During a read, the SPI master samples SDIO on SCLK rising edges and updates
`SPI_MISO` after the byte completes.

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
