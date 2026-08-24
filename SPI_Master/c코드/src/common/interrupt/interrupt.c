/*
 * interrupt.c
 *
 *  Created on: 2026. 6. 26.
 *      Author: kccistc
 */

#include "xintc.h"
#include "interrupt.h"
#include "xparameters.h"
#include "xil_exception.h"
#include "../delay/delay.h"
#include "../../driver/FND/FND.h"
#include "../../HAL/UART/UART.h"
#include "../../HAL/SPI/SPI.h"
#include "../../driver/LED/LED.h"

XIntc IntrController;
extern uint8_t rx_data;
extern uint8_t slave_sw;

void TMR_ISR(void *CallbackRef) {
	FND_Excute();
	incTick();
}

void UART_ISR(void *CallbackRef) {
	rx_data = UART_Receive(UART0);
}

void SPI_ISR(void *CallbackRef) {
	slave_sw = SPI_Receive(SPI0);
	LED_WritePort8(LED_HIGH_GPIO, slave_sw);
	//FND_SetNum(slave_sw);
}

int SetupInterruptSystem() {
	int status;

	// 1,3,5 고정 ==> 2,4만 수정하면 됨.
	// ** 변경 없음.
	// 1. 인터럽트 컨트롤러 초기화
	status = XIntc_Initialize(&IntrController, INTC_DEV_ID);
	if (status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	// 2-1. TMR_ISR 함수를 Intc와 연결
	status = XIntc_Connect(&IntrController, TMR_VEC_ID,
			(XInterruptHandler) TMR_ISR, (void *) 0);
	if (status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	// 2-2. UART_ISR 함수를 Intc와 연결
	status = XIntc_Connect(&IntrController, UART_VEC_ID,
			(XInterruptHandler) UART_ISR, (void *) 0);
	if (status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	// 2-3. SPI_ISR 함수를 Intc와 연결
	status = XIntc_Connect(&IntrController, SPI_VEC_ID,
			(XInterruptHandler) SPI_ISR, (void *) 0);
	if (status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	// ** 변경 없음.
	// 3. Interrupt Controller 시작(Hardware Mode)
	status = XIntc_Start(&IntrController, XIN_REAL_MODE);
	if (status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	// 4. 각각의 인터럽트 채널 활성화
	XIntc_Enable(&IntrController, TMR_VEC_ID);
	XIntc_Enable(&IntrController, UART_VEC_ID);
	XIntc_Enable(&IntrController, SPI_VEC_ID);

	// ** 변경 없음.
	// 5. MicroBlaze의 Exception 초기화 및 활성화
	Xil_ExceptionInit();
	Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_INT,
			(Xil_ExceptionHandler) XIntc_InterruptHandler, &IntrController);
	Xil_ExceptionEnable();

	return XST_SUCCESS;
}

