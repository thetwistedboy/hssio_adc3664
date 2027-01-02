# hssio_adc3664

RTL and C software support for an AMD/Xilinx HSSIO interface to an
ADC3664-style ADC. The project is divided into FPGA firmware (`fw/`) and
software-side register/control helpers (`sw/`).

## Project overview

The FPGA firmware samples parallel HSSIO data, detects the frame-clock
alignment pattern, performs optional bit slip, captures selected samples,
and presents captured words as an AXI Stream. An AXI-Lite controller exposes
the datapath controls, status, a three-wire SPI master, and six HSSIO
delay-line control channels. The C layer provides register offsets,
data structures, and helper functions for accessing the AXI-Lite controller
from embedded software.

The maintained project files are tracked by Git. The local
`fw/vivado_hssio_adc3664/` Vivado project directory is intentionally ignored
by `fw/.gitignore`; generated IP, cache, run, simulation, and local project
files under that directory are therefore not part of this file inventory.

## File descriptions

### Top-level

| File | High-level description |
|---|---|
| [`README.md`](README.md) | Project overview and high-level description of every maintained tracked file. |

### FPGA firmware (`fw/`)

| File | High-level description |
|---|---|
| [`fw/.gitignore`](fw/.gitignore) | Ignores the local `vivado_*` project directories so Vivado-generated and local project artifacts are not tracked. |
| [`fw/.vscode/settings.json`](fw/.vscode/settings.json) | VS Code Verilog settings for the `iverilog` linter and include search from the firmware directory. |
| [`fw/README.md`](fw/README.md) | Detailed integration and AXI-Lite register-map documentation for `hssio_cntrl_axil.v`. |
| [`fw/fclk_framer.v`](fw/fclk_framer.v) | Parameterized frame-clock pattern matcher that searches a parallel word for an 8-bit `11111111` window and reports the matching start index. |
| [`fw/hssio_cntrl_axil.v`](fw/hssio_cntrl_axil.v) | AXI-Lite slave controller for the HSSIO datapath, three-wire SPI master, and six delay-line control channels. It implements the register map and connects internal modules to external pins. |
| [`fw/hssio_datapath.v`](fw/hssio_datapath.v) | HSSIO capture datapath. It accepts parallel I/Q/frame-clock words, latches control settings, detects trigger modes, performs frame-clock-based bit slip, captures samples, and outputs AXI Stream data. |
| [`fw/hssio_datapath_rtl_issues.txt`](fw/hssio_datapath_rtl_issues.txt) | Ordered RTL review notes for `hssio_datapath.v`, `fclk_framer.v`, and `sync_n.v`, including resolved issues, application limitations, and low-severity design observations. |
| [`fw/spi_3wire_master.v`](fw/spi_3wire_master.v) | Parameterized three-wire SPI master for one-byte read/write transfers. It controls active-low CS, Mode 0 SCLK, bidirectional SDIO, clock division, busy/done status, and CS hold behavior. |
| [`fw/sync_n.v`](fw/sync_n.v) | Parameterized multi-stage synchronizer for passing a bus or control value between clock domains with active-low reset. |

### Embedded software (`sw/`)

| File | High-level description |
|---|---|
| [`sw/hssio_cntrl.c`](sw/hssio_cntrl.c) | C implementation of the HSSIO controller driver. It initializes a controller instance, performs register reads/writes, and provides datapath, SPI, and delay-line helper APIs. |
| [`sw/hssio_cntrl.h`](sw/hssio_cntrl.h) | C header for the HSSIO controller driver. It defines AXI-Lite register offsets, controller/trigger/SPI types, and the public initialization, datapath, SPI, and delay-line function prototypes. |

## Firmware relationships

- `hssio_cntrl_axil.v` instantiates `hssio_datapath.v` and
  `spi_3wire_master.v`, and uses `sync_n.v` to synchronize datapath status
  signals into the AXI-Lite clock domain.
- `hssio_datapath.v` instantiates `fclk_framer.v` to locate the frame-clock
  alignment sequence and uses `sync_n.v` for control synchronization.
- `hssio_cntrl_axil.v` exposes the AXI-Lite register interface and physical
  SPI/delay-line pins. The C driver in `sw/hssio_cntrl.c` uses the offsets
  declared in `sw/hssio_cntrl.h` to access that register map.

For detailed AXI-Lite register behavior and usage sequences, see
[`fw/README.md`](fw/README.md).
