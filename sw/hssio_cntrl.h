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

// Options types
typedef enum {
    TRIGGER_MODE_SINGLE,
    TRIGGER_MODE_BURST,
    TRIGGER_MODE_CONT,
} TriggerModes_t;

typedef enum {
    SPI_READ,
    SPI_WRITE
} Spi_RW_t;

// Basic AXI-Lite initialization and register read/write functions
// User should not need to interact with these, but they are there if you want to
int HssioCntrl_Initialize(HssioCntrl *InstancePtr, UINTPTR BaseAddress);
int HssioCntrl_RegWrite(HssioCntrl *InstancePtr, u32 Offset, u32 Data);
int HssioCntrl_RegRead(HssioCntrl *InstancePtr, u32 Offset, u32 *Data);

// Functions to interact with the datapath
int HssioCntrl_Datapath_SetRun(HssioCntrl *InstancePtr, u32 Run);
int HssioCntrl_Datapath_GetRun(HssioCntrl *InstancePtr, u32 *Run);
int HssioCntrl_Datapath_Trigger(HssioCntrl *InstancePtr);
int HssioCntrl_Datapath_SetTriggerMode(HssioCntrl *InstancePtr, TriggerModes_t TriggerMode);
int HssioCntrl_Datapath_GetTriggerMode(HssioCntrl *InstancePtr, TriggerModes_t *TriggerMode);
int HssioCntrl_Datapath_SetCaptureLength(HssioCntrl *InstancePtr, u32 Length);
int HssioCntrl_Datapath_GetCaptureLength(HssioCntrl *InstancePtr, u32 *Length);
int HssioCntrl_Datapath_SetBitslip(HssioCntrl *InstancePtr, u32 Bitslip);
int HssioCntrl_Datapath_GetBitslip(HssioCntrl *InstancePtr, u32 *Bitslip);
int HssioCntrl_Datapath_GetBusy(HssioCntrl *InstancePtr, u32 *Busy);
int HssioCntrl_Datapath_GetSlipMatch(HssioCntrl *InstancePtr, u32 *SlipMatch);

// Functions to interact with the 3-wire SPI
int HssioCntrl_Spi_SetClockDiv(HssioCntrl *InstancePtr, u32 SpiClockDiv);
int HssioCntrl_Spi_GetClockDiv(HssioCntrl *InstancePtr, u32 *SpiClockDiv);
int HssioCntrl_Spi_SetCS(HssioCntrl *InstancePtr, u32 CS_En);
int HssioCntrl_Spi_GetCS(HssioCntrl *InstancePtr, u32 *CS_En);
int HssioCntrl_Spi_Transfer(HssioCntrl *InstancePtr, u8 *Buffer, u32 BufferLen, Spi_RW_t rw);
int HssioCntrl_Spi_SetRW(HssioCntrl *InstancePtr, Spi_RW_t rw);
int HssioCntrl_Spi_GetRW(HssioCntrl *InstancePtr, Spi_RW_t *rw);
int HssioCntrl_Spi_GetBusy(HssioCntrl *InstancePtr, u32 *Busy);


// Functions to interact with the HSSIO delay lines
int HssioCntrl_SetChDelaySequence(HssioCntrl *InstancePtr, u32 Channel, u32 Delay, u32 *DelayReadback);
int HssioCntrl_SetEnVtcx(HssioCntrl *InstancePtr, u32 Channel, u32 EnVtc);
int HssioCntrl_GetEnVtcx(HssioCntrl *InstancePtr, u32 Channel, u32 *EnVtc);
int HssioCntrl_Loadx(HssioCntrl *InstancePtr, u32 Channel);
int HssioCntrl_SetDelayx_in(HssioCntrl *InstancePtr, u32 Channel, u32 Delay);
int HssioCntrl_GetDelayx_in(HssioCntrl *InstancePtr, u32 Channel, u32 *Delay);
int HssioCntrl_GetDelayx_out(HssioCntrl *InstancePtr, u32 Channel, u32 *Delay);

#endif /* HSSIO_CNTRL_REGS_H */
