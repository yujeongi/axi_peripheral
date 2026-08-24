#include "xil_printf.h"
#include "common/delay/delay.h"
#include "ap/StopWatch/StopWatch.h"
#include "HAL/SPI/SPI.h"
#include "driver/LED/LED.h"
#include "HAL/TMR/TMR.h"


int main() {
    StopWatch_Init();

    TMR_SetPSC(TMR0, 100 - 1);
    TMR_SetARR(TMR0, 1000 - 1);
    TMR_StartInterrupt(TMR0);
    TMR_StartTimer(TMR0);

    SetupInterruptSystem();
    while (1) {
        StopWatch_Excute();
    }
}
