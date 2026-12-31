
#include "hssio_cntrl.h"
#include "xil_types.h"
#include "xstatus.h"
#include "xil_io.h"
#include "xil_assert.h"
#include "xil_printf.h"
#include "xil_cache.h"
#include <cstddef>




int HssioCntrl_Initialize(HssioCntrl *InstancePtr, UINTPTR BaseAddress) {
    if(InstancePtr == NULL){
        return XST_FAILURE;
    }

    InstancePtr->BaseAddress = BaseAddress;

    u32 ID = IP_READ_REG(HSSIO_CNTRL_ID_OFFSET);
    if(ID != 0xDEADBEEF){
        return XST_FAILURE;
    }

    InstancePtr->IsReady = XIL_COMPONENT_IS_READY;

    return XST_SUCCESS;
}