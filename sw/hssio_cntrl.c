
#include "hssio_cntrl.h"
#include "sleep.h"
#include "xil_types.h"
#include "xstatus.h"
#include "xil_io.h"
#include "xil_assert.h"
#include "xil_printf.h"
#include "xil_cache.h"
#include <cstddef>
#include <locale>


// *******************************************************************
// *******************************************************************
// 
// Basic AXI-Lite initialization and register read/write functions
// User should not need to interact with these, but they are there if you want to
// 
// *******************************************************************
// *******************************************************************

/**
 * @brief Initialize an HSSIO controller instance and verify its register-map ID.
 *
 * @param[in,out] InstancePtr Pointer to the controller instance to initialize.
 * @param[in] BaseAddress AXI-Lite base address of the HSSIO controller.
 * @return XST_SUCCESS when the controller ID matches and the instance is ready;
 *         otherwise XST_FAILURE.
 */
int HssioCntrl_Initialize(HssioCntrl *InstancePtr, UINTPTR BaseAddress) {
    if(InstancePtr == NULL){
        return XST_FAILURE;
    }

    InstancePtr->BaseAddress = BaseAddress;

    u32 ID = Xil_In32(InstancePtr->BaseAddress + HSSIO_CNTRL_ID_OFFSET);
    if(ID != 0xDEADBEEF){
        return XST_FAILURE;
    }

    InstancePtr->IsReady = XIL_COMPONENT_IS_READY;

    return XST_SUCCESS;
}


/**
 * @brief Write one 32-bit value to an HSSIO controller register.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Offset Byte offset from the controller base address.
 * @param[in] Data 32-bit value to write to the register.
 * @return Register-write status, normally XST_SUCCESS.
 */
int HssioCntrl_RegWrite(HssioCntrl *InstancePtr, u32 Offset, u32 Data){
    UINTPTR BaseAddress = InstancePtr->BaseAddress;

    Xil_Out32(BaseAddress + Offset, Data);

    return XST_SUCCESS;
}


/**
 * @brief Read one 32-bit value from an HSSIO controller register.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Offset Byte offset from the controller base address.
 * @param[out] Data Pointer that receives the register value.
 * @return Register-read status, normally XST_SUCCESS.
 */
int HssioCntrl_RegRead(HssioCntrl *InstancePtr, u32 Offset, u32 *Data){
    UINTPTR BaseAddress = InstancePtr->BaseAddress;

    *Data = Xil_In32(BaseAddress + Offset);

    return XST_SUCCESS;
}


// *******************************************************************
// *******************************************************************
// 
// Functions to interact with the datapath
// 
// *******************************************************************
// *******************************************************************
/**
 * @brief Enable or disable datapath run operation.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Run Nonzero to enable run operation; zero to disable it.
 * @return Register-write status.
 */
HssioCntrl_Datapath_SetRun(HssioCntrl *InstancePtr, u32 Run){
    int status;
    u32 reg = (Setting == 0) ? 0x0 : 0x1;

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_RUN_OFFSET, reg);
    
    return status;
}


/**
 * @brief Read the datapath run state.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] Run Pointer that receives the run state bit.
 * @return Register-read status.
 */
int HssioCntrl_Datapath_GetRun(HssioCntrl *InstancePtr, u32 *Run){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_RUN_OFFSET, reg);
    
    *Run = reg & 0x1;

    return status;
}


/**
 * @brief Assert the datapath trigger register.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @return Register-write status.
 */
int HssioCntrl_Datapath_Trigger(HssioCntrl *InstancePtr){
    int status;

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_TRIGGER_OFFSET, 0x1);
    
    return status;
}


/**
 * @brief Set the datapath trigger mode.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] TriggerMode Desired single, burst, or continuous trigger mode.
 * @return Register-write status.
 */
int HssioCntrl_Datapath_SetTriggerMode(HssioCntrl *InstancePtr, TriggerModes_t TriggerMode){
    int status;
    u32 mode;
    
    switch(TriggerMode){
        case TRIGGER_MODE_SINGLE:
            mode = 0x0;
            break;
        case TRIGGER_MODE_BURST:
            mode = 0x1;
            break;
        case TRIGGER_MODE_CONT:
            mode = 0x2;
            break;
        default:
            mode = 0x0;
            break;
    }

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_TRIGGER_MODE_OFFSET, mode);
    
    return status;
}


/**
 * @brief Read the configured datapath trigger mode.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] TriggerMode Pointer that receives the decoded trigger mode.
 * @return XST_SUCCESS when the register value is valid; otherwise XST_FAILURE.
 */
int HssioCntrl_Datapath_GetTriggerMode(HssioCntrl *InstancePtr, TriggerModes_t *TriggerMode){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_TRIGGER_MODE_OFFSET, &reg);
    
    reg &= 0x3;

    switch(reg){
        case TRIGGER_MODE_SINGLE:
            *TriggerMode = 0x0;
            break;
        case TRIGGER_MODE_BURST:
            *TriggerMode = 0x1;
            break;
        case TRIGGER_MODE_CONT:
            *TriggerMode = 0x2;
            break;
        default:
            *TriggerMode = 0xFFFFFFFF;
            status = XST_FAILURE;
            break;
    }

    return status;
}


/**
 * @brief Set the datapath capture length.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Length Capture length value to write to the controller.
 * @return Register-write status.
 */
int HssioCntrl_Datapath_SetCaptureLength(HssioCntrl *InstancePtr, u32 Length){
    int status;

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_CAPTURE_LENGTH_OFFSET, Length);
    
    return status;
}


/**
 * @brief Read the configured datapath capture length.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] Length Pointer that receives the capture length.
 * @return Register-read status.
 */
int HssioCntrl_Datapath_GetCaptureLength(HssioCntrl *InstancePtr, u32 *Length){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_CAPTURE_LENGTH_OFFSET, &reg);
    
    *Length = reg;

    return status;
}


/**
 * @brief Assert or deassert the datapath bitslip control.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Bitslip Nonzero to assert bitslip; zero to deassert it.
 * @return Register-write status.
 */
int HssioCntrl_Datapath_SetBitslip(HssioCntrl *InstancePtr, u32 Bitslip){
    int status;
    u32 reg = (BitSlip == 0) ? 0x0, 0x1;
    
    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_BIT_SLIP_OFFSET, reg);
    
    return status;
}


/**
 * @brief Read the datapath bitslip control state.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] Bitslip Pointer that receives the bitslip control state.
 * @return Register-read status.
 */
int HssioCntrl_Datapath_GetBitslip(HssioCntrl *InstancePtr, u32 *Bitslip){
    int status;
    u32 reg;
    
    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_BIT_SLIP_OFFSET, &reg);

    *Bitslip = reg & 0x1;

    return status;
}


/**
 * @brief Read the datapath busy state.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] Busy Pointer that receives the busy state bit.
 * @return Register-read status.
 */
int HssioCntrl_Datapath_GetBusy(HssioCntrl *InstancePtr, u32 *Busy){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_BUSY_OFFSET, &reg);

    *Busy = reg & 0x1;
    
    return status;
}


/**
 * @brief Read the datapath slip-match state.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] SlipMatch Pointer that receives the slip-match state bit.
 * @return Register-read status.
 */
int HssioCntrl_Datapath_GetSlipMatch(HssioCntrl *InstancePtr, u32 *SlipMatch){
    int status;
    u32 reg;

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_SLIP_MATCH_OFFSET, &reg);

    *SlipMatch = reg & 0x1;
    
    return status;
}


// *******************************************************************
// *******************************************************************
// 
// Functions to interact with the 3-wire SPI
// 
// *******************************************************************
// *******************************************************************
/**
 * @brief Set the SPI clock-divider value.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] SpiClockDiv Clock-divider value to write to the SPI controller.
 * @return Register-write status.
 */
int HssioCntrl_Spi_SetClockDiv(HssioCntrl *InstancePtr, u32 SpiClockDiv){
    int status;

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_SPI_CLK_DIV_OFFSET, SpiClockDiv);

    return status;
}


/**
 * @brief Read the configured SPI clock-divider value.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] SpiClockDiv Pointer that receives the clock-divider value.
 * @return Register-read status.
 */
int HssioCntrl_Spi_GetClockDiv(HssioCntrl *InstancePtr, u32 *SpiClockDiv){
    int status;
    u32 reg;

    status =  HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_SPI_CLK_DIV_OFFSET, &reg);

    *SpiClockDiv = reg;

    return status;
}


/**
 * @brief Enable or disable the SPI chip-select output.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] CS_En Nonzero to enable chip select; zero to disable it.
 * @return Register-write status.
 */
int HssioCntrl_Spi_SetCS(HssioCntrl *InstancePtr, u32 CS_En){
    int status;
    u32 reg = (CS_En == 0) ? 0x0 : 0x1;

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_SPI_CS_EN_OFFSET, reg);

    return status;
}


/**
 * @brief Read the SPI chip-select enable state.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] CS_En Pointer that receives the chip-select enable bit.
 * @return Register-read status.
 */
int HssioCntrl_Spi_GetCS(HssioCntrl *InstancePtr, u32 *CS_En){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_SPI_CS_EN_OFFSET, &reg);

    *CS_En = reg & 0x1;

    return status;
}


/**
 * @brief Transfer one or more bytes over the 3-wire SPI interface.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in,out] Buffer Pointer to the byte buffer used by the transfer.
 * @param[in] BufferLen Number of bytes to transfer from the buffer.
 * @param[in] rw SPI read or write operation to perform.
 * @return Status of the final register operation performed by the transfer.
 */
int HssioCntrl_Spi_Transfer(HssioCntrl *InstancePtr, u8 *Buffer, u32 BufferLen, Spi_RW_t rw){
    int status;
    u32 busy;

    // Set for a read or a write operation
    status = HssioCntrl_Spi_SetRW(InstancePtr, rw);

    // Wait for SPI busy to be ready
    do{
        status = HssioCntrl_Spi_GetBusy(InstancePtr, &busy)
    } while (busy);

    for (int i = 0; i < BufferLen; i++){
        // Transfer a byte
        status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_SPI_MOSI_OFFSET, Buffer[i])

        // Block until SPI bus is ready again
        do{
            status = HssioCntrl_Spi_GetBusy(InstancePtr, &busy)
        } while (busy);
    }

    return status
}


/**
 * @brief Set the SPI read/write direction.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] rw Desired SPI read or write operation.
 * @return Register-write status.
 */
int HssioCntrl_Spi_SetRW(HssioCntrl *InstancePtr, Spi_RW_t rw){
    int status;
    u32 reg;

    switch(rw){
        case SPI_READ:
            reg = 0x1;
            break;
        case SPI_WRITE:
            reg = 0x0;
            break;
        default:
            reg = 0x1;
            break;
    }

    status = HssioCntrl_RegWrite(InstancePtr, HSSIO_CNTRL_SPI_RW_OFFSET, reg);

    return status;
}


/**
 * @brief Read the configured SPI read/write direction.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] rw SPI mode value to be replaced with the decoded register state.
 * @return Register-read status.
 */
int HssioCntrl_Spi_GetRW(HssioCntrl *InstancePtr, Spi_RW_t rw){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_SPI_RW_OFFSET, &reg);

    reg &= 0x1;

    switch(reg){
        case 0x0:
            rw = SPI_WRITE;
            break;
        case 0x1:
            rw = SPI_READ;
            break;
        default:
            reg = SPI_READ;
            status = XST_FAILURE;
            break;
    }

    return status;
}


/**
 * @brief Read the SPI controller busy state.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[out] Busy Pointer that receives the SPI busy state bit.
 * @return Register-read status.
 */
int HssioCntrl_Spi_GetBusy(HssioCntrl *InstancePtr, u32 *Busy){
    int status;
    u32 reg;

    status = HssioCntrl_RegRead(InstancePtr, HSSIO_CNTRL_SPI_BUSY_OFFSET, &reg);

    *Busy = reg & 0x1;

    return status;
}


// *******************************************************************
// *******************************************************************
// 
// Functions to interact with the HSSIO delay lines
// 
// *******************************************************************
// *******************************************************************
/**
 * @brief Look up the enable-VTC register offset for a delay channel.
 *
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @param[out] Offset Pointer that receives the channel's enable-VTC offset.
 * @return XST_SUCCESS for a valid channel; otherwise XST_FAILURE.
 */
static int HssioCntrl_DelayChOffsetLookup(u32 Channel, u32 *Offset){
    switch(Channel){
        case 0:
            *Offset = HSSIO_CNTRL_EN_VTC0_OFFSET;
            break;
        case 1:
            *Offset = HSSIO_CNTRL_EN_VTC1_OFFSET;
            break;
        case 2:
            *Offset = HSSIO_CNTRL_EN_VTC2_OFFSET;
            break;
        case 3:
            *Offset = HSSIO_CNTRL_EN_VTC3_OFFSET;
            break;
        case 4:
            *Offset = HSSIO_CNTRL_EN_VTC4_OFFSET;
            break;
        case 5:
            *Offset = HSSIO_CNTRL_EN_VTC5_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    return XST_SUCCESS;
}


/**
 * @brief Program a delay channel and read back its resulting output delay.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @param[in] Delay Delay value to program into the channel.
 * @param[out] DelayReadback Pointer that receives the programmed channel's output delay.
 * @return Status of the final delay readback operation.
 */
int HssioCntrl_SetChDelaySequence(HssioCntrl *InstancePtr, u32 Channel, u32 Delay, u32 *DelayReadback){
    int status;
    
    status = HssioCntrl_SetEnVtcx(InstancePtr, Channel, 0);

    usleep(1);

    status = HssioCntrl_SetDelayx_in(InstancePtr, Channel, Delay);
    status = HssioCntrl_Loadx(InstancePtr, Channel);

    usleep(1);

    status = HssioCntrl_GetDelayx_out(InstancePtr, Channel, DelayReadback);

    return status;
}


/**
 * @brief Enable or disable the VTC for one delay channel.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @param[in] EnVtc Nonzero to enable VTC; zero to disable it.
 * @return Register-write status, or XST_FAILURE for an invalid channel.
 */
int HssioCntrl_SetEnVtcx(HssioCntrl *InstancePtr, u32 Channel, u32 EnVtc){
    int status;
    u32 reg = (EnVtc == 0) ? 0x0 : 0x1;
    u32 Offset;

    switch(Channel){
        case 0:
            Offset = HSSIO_CNTRL_EN_VTC0_OFFSET;
            break;
        case 1:
            Offset = HSSIO_CNTRL_EN_VTC1_OFFSET;
            break;
        case 2:
            Offset = HSSIO_CNTRL_EN_VTC2_OFFSET;
            break;
        case 3:
            Offset = HSSIO_CNTRL_EN_VTC3_OFFSET;
            break;
        case 4:
            Offset = HSSIO_CNTRL_EN_VTC4_OFFSET;
            break;
        case 5:
            Offset = HSSIO_CNTRL_EN_VTC5_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    status = HssioCntrl_RegWrite(InstancePtr, Offset, reg);

    return status;
}


/**
 * @brief Read the VTC enable state for one delay channel.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @param[out] EnVtc Pointer that receives the VTC enable state.
 * @return Register-read status, or XST_FAILURE for an invalid channel.
 */
int HssioCntrl_GetEnVtcx(HssioCntrl *InstancePtr, u32 Channel, u32 *EnVtc){
    int status;
    u32 reg;
    u32 Offset;

    switch(Channel){
        case 0:
            *Offset = HSSIO_CNTRL_EN_VTC0_OFFSET;
            break;
        case 1:
            *Offset = HSSIO_CNTRL_EN_VTC1_OFFSET;
            break;
        case 2:
            *Offset = HSSIO_CNTRL_EN_VTC2_OFFSET;
            break;
        case 3:
            *Offset = HSSIO_CNTRL_EN_VTC3_OFFSET;
            break;
        case 4:
            *Offset = HSSIO_CNTRL_EN_VTC4_OFFSET;
            break;
        case 5:
            *Offset = HSSIO_CNTRL_EN_VTC5_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    status = HssioCntrl_RegRead(InstancePtr, Offset, &reg);

    *EnVtc = reg & 0x1;

    return status;
}


/**
 * @brief Assert the load control for one delay channel.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @return Register-write status, or XST_FAILURE for an invalid channel.
 */
int HssioCntrl_Loadx(HssioCntrl *InstancePtr, u32 Channel){
    int status;
    u32 Offset;

    switch(Channel){
        case 0:
            Offset = HSSIO_CNTRL_LOAD0_OFFSET;
            break;
        case 1:
            Offset = HSSIO_CNTRL_LOAD1_OFFSET;
            break;
        case 2:
            Offset = HSSIO_CNTRL_LOAD2_OFFSET;
            break;
        case 3:
            Offset = HSSIO_CNTRL_LOAD3_OFFSET;
            break;
        case 4:
            Offset = HSSIO_CNTRL_LOAD4_OFFSET;
            break;
        case 5:
            Offset = HSSIO_CNTRL_LOAD5_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    status = HssioCntrl_RegWrite(InstancePtr, Offset, 0x1);

    return status;
}


/**
 * @brief Write a delay value to one channel's input-delay register.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @param[in] Delay Delay value to write to the channel's input register.
 * @return Register-write status, or XST_FAILURE for an invalid channel.
 */
int HssioCntrl_SetDelayx_in(HssioCntrl *InstancePtr, u32 Channel, u32 Delay){
    int status;
    u32 Offset;

    switch(Channel){
        case 0:
            Offset = HSSIO_CNTRL_DELAY0_IN_OFFSET;
            break;
        case 1:
            Offset = HSSIO_CNTRL_DELAY1_IN_OFFSET;
            break;
        case 2:
            Offset = HSSIO_CNTRL_DELAY2_IN_OFFSET;
            break;
        case 3:
            Offset = HSSIO_CNTRL_DELAY3_IN_OFFSET;
            break;
        case 4:
            Offset = HSSIO_CNTRL_DELAY4_IN_OFFSET;
            break;
        case 5:
            Offset = HSSIO_CNTRL_DELAY5_IN_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    status = HssioCntrl_RegWrite(InstancePtr, Offset, Delay);
    
    return status;
}


/**
 * @brief Read one channel's input-delay register.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] Channel Delay channel number, from 0 through 5.
 * @param[out] Delay Pointer that receives the input-delay register value.
 * @return Register-read status, or XST_FAILURE for an invalid channel.
 */
int HssioCntrl_GetDelayx_in(HssioCntrl *InstancePtr, u32 Channel, u32 *Delay){
    int status;
    u32 Offset;

    switch(Channel){
        case 0:
            Offset = HSSIO_CNTRL_DELAY0_IN_OFFSET;
            break;
        case 1:
            Offset = HSSIO_CNTRL_DELAY1_IN_OFFSET;
            break;
        case 2:
            Offset = HSSIO_CNTRL_DELAY2_IN_OFFSET;
            break;
        case 3:
            Offset = HSSIO_CNTRL_DELAY3_IN_OFFSET;
            break;
        case 4:
            Offset = HSSIO_CNTRL_DELAY4_IN_OFFSET;
            break;
        case 5:
            Offset = HSSIO_CNTRL_DELAY5_IN_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    status = HssioCntrl_RegRead(InstancePtr, Offset, &Delay);

    return status;
}


/**
 * @brief Read one channel's output-delay register.
 *
 * @param[in] InstancePtr Pointer to an initialized controller instance.
 * @param[in] x Delay channel number, from 0 through 5.
 * @param[out] Delay Pointer that receives the output-delay register value.
 * @return Register-read status, or XST_FAILURE for an invalid channel.
 */
int HssioCntrl_GetDelayx_out(HssioCntrl *InstancePtr, u32 x, u32 *Delay){
    int status;
    u32 Offset;

    switch(Channel){
        case 0:
            Offset = HSSIO_CNTRL_DELAY0_OUT_OFFSET;
            break;
        case 1:
            Offset = HSSIO_CNTRL_DELAY1_OUT_OFFSET;
            break;
        case 2:
            Offset = HSSIO_CNTRL_DELAY2_OUT_OFFSET;
            break;
        case 3:
            Offset = HSSIO_CNTRL_DELAY3_OUT_OFFSET;
            break;
        case 4:
            Offset = HSSIO_CNTRL_DELAY4_OUT_OFFSET;
            break;
        case 5:
            Offset = HSSIO_CNTRL_DELAY5_OUT_OFFSET;
            break;
        default:
            return XST_FAILURE;
    }

    status = HssioCntrl_RegRead(InstancePtr, Offset, &Delay);

    return status;
}