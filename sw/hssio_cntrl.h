#ifndef HSSIO_CNTRL_REGS_H
#define HSSIO_CNTRL_REGS_H

#include "xil_types.h"
#include "xstatus.h"
#include "xil_io.h"
#include "xil_assert.h"
#include "xil_printf.h"
#include "xil_cache.h"
#include <cstddef>

/*
 * Byte offsets for the hssio_cntrl AXI-Lite register map.
 * Add the controller base address to these offsets when accessing a register.
 */


#define HSSIO_CNTRL_ID_OFFSET              0x00U

#define HSSIO_CNTRL_RUN_OFFSET             0x04U
#define HSSIO_CNTRL_TRIGGER_MODE_OFFSET    0x08U
#define HSSIO_CNTRL_TRIGGER_OFFSET         0x0CU
#define HSSIO_CNTRL_CAPTURE_LENGTH_OFFSET  0x10U
#define HSSIO_CNTRL_BIT_SLIP_OFFSET        0x14U
#define HSSIO_CNTRL_BUSY_OFFSET            0x18U
#define HSSIO_CNTRL_SLIP_MATCH_OFFSET      0x1CU

#define HSSIO_CNTRL_SPI_CLK_DIV_OFFSET     0x20U
#define HSSIO_CNTRL_SPI_CS_EN_OFFSET       0x24U
#define HSSIO_CNTRL_SPI_XFER_START_OFFSET  0x28U
#define HSSIO_CNTRL_SPI_RW_OFFSET          0x2CU
#define HSSIO_CNTRL_SPI_MOSI_OFFSET        0x30U
#define HSSIO_CNTRL_SPI_MISO_OFFSET        0x34U
#define HSSIO_CNTRL_SPI_BUSY_OFFSET        0x38U
#define HSSIO_CNTRL_SPI_DONE_OFFSET        0x3CU

#define HSSIO_CNTRL_EN_VTC0_OFFSET         0x40U
#define HSSIO_CNTRL_LOAD0_OFFSET           0x44U
#define HSSIO_CNTRL_DELAY0_IN_OFFSET       0x48U
#define HSSIO_CNTRL_DELAY0_OUT_OFFSET      0x4CU

#define HSSIO_CNTRL_EN_VTC1_OFFSET         0x50U
#define HSSIO_CNTRL_LOAD1_OFFSET           0x54U
#define HSSIO_CNTRL_DELAY1_IN_OFFSET       0x58U
#define HSSIO_CNTRL_DELAY1_OUT_OFFSET      0x5CU

#define HSSIO_CNTRL_EN_VTC2_OFFSET         0x60U
#define HSSIO_CNTRL_LOAD2_OFFSET           0x64U
#define HSSIO_CNTRL_DELAY2_IN_OFFSET       0x68U
#define HSSIO_CNTRL_DELAY2_OUT_OFFSET      0x6CU

#define HSSIO_CNTRL_EN_VTC3_OFFSET         0x70U
#define HSSIO_CNTRL_LOAD3_OFFSET           0x74U
#define HSSIO_CNTRL_DELAY3_IN_OFFSET       0x78U
#define HSSIO_CNTRL_DELAY3_OUT_OFFSET      0x7CU

#define HSSIO_CNTRL_EN_VTC4_OFFSET         0x80U
#define HSSIO_CNTRL_LOAD4_OFFSET           0x84U
#define HSSIO_CNTRL_DELAY4_IN_OFFSET       0x88U
#define HSSIO_CNTRL_DELAY4_OUT_OFFSET      0x8CU

#define HSSIO_CNTRL_EN_VTC5_OFFSET         0x90U
#define HSSIO_CNTRL_LOAD5_OFFSET           0x94U
#define HSSIO_CNTRL_DELAY5_IN_OFFSET       0x98U
#define HSSIO_CNTRL_DELAY5_OUT_OFFSET      0x9CU

// HSSIO Controller base type. Includes a 3-wire SPI controller for access to the ADC3664
typedef struct{
    UINTPTR BaseAddress;
    u32 IsReady;
} HssioCntrl;

#define IP_WRITE_REG(offset, val)  Xil_Out32((MY_IP_BASEADDR) + (offset), (val))
#define IP_READ_REG(offset)        Xil_In32((MY_IP_BASEADDR) + (offset))

// Basic AXI-Lite initialization and register read/write functions
int HssioCntrl_Initialize(HssioCntrl *InstancePtr, UINTPTR BaseAddress);

// Functions to interact with the datapath


// Functions to interfact with the 3-wire SPI to the ADC3664


// Functions to interfact with the HSSIO delay lines

#endif /* HSSIO_CNTRL_REGS_H */
