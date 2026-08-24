/*
 * FND.c
 *
 *  Created on: 2026. 6. 24.
 *      Author: kccistc
 */

#include "FND.h"

uint32_t fndNumber = 0;
uint32_t fndDPData = 0;

void FND_Init() {
	GPIO_SetMode(FND_DATA_GPIO, 0xff); // fnd_data

	uint32_t fndComTemp = GPIO_GetCR(FND_COM_GPIO); // GPIOB[3:0] : output.
	fndComTemp |= 0x0f;
	GPIO_SetMode(FND_COM_GPIO, fndComTemp);
}

void FND_SetNum(uint32_t num) {
	fndNumber = num;
}
void FND_Excute() {
	FND_DispNum(fndNumber);
}

void FND_SelDigit(uint32_t digit) {
	uint32_t digitPos;

	digitPos = GPIO_GetODR(FND_COM_GPIO);
	digitPos = (digitPos & 0x0f) & ~(1 << digit);
	//digitPos = (digitPos | 0x0f) & ~(1 << digit);

	GPIO_WritePort(FND_COM_GPIO, digitPos);
}

void FND_SetDP(uint32_t fndDigitSel, uint32_t fndDpState) {
	if (fndDpState == FND_DP_ON) {
		fndDPData |= 1 << fndDigitSel;
	} else { // if clear
		fndDPData &= ~(1 << fndDigitSel);
	}
}

void FND_DispDigit(uint32_t num, uint32_t fndDP) { // 1이면 dp를 킴.
	uint32_t fndData;
	uint8_t fndFont[16] = { 0xc0, 0xf9, 0xa4, 0xb0, 0x99, 0x92, 0x82, 0xf8,
			0x80, 0x90, 0x88, 0x83, 0xc6, 0xa1, 0x86, 0x8e }; // decoder

	if (fndDP) {
		// 1<<7 or 0x80
		fndData = fndFont[num] & ~(0x80); // 7번째 bit를 0으로 만들어야 켜짐.
	} else {
		fndData = fndFont[num] | (0x80); // seg dp off.

	}
	GPIO_WritePort(FND_DATA_GPIO, fndData);
}

void FND_DispAllOff() {
	uint32_t digitPos;

	digitPos = GPIO_GetODR(FND_COM_GPIO);
	digitPos = (digitPos | 0x0f);

	GPIO_WritePort(FND_COM_GPIO, digitPos);
}
void FND_DispNum(uint32_t num) {

	static uint32_t fndDigitState = 0;
	fndDigitState = (fndDigitState + 1) % 4; // 0~3

	FND_DispAllOff();
	switch (fndDigitState) {
	case 0:
		FND_DispDigit(num % 10, fndDPData & 0x01); // masking
		FND_SelDigit(FND_DIGIT_0);
		break;
	case 1:
		FND_DispDigit((num / 10) % 10, fndDPData & 0x02); // 1 참, 0 거짓.
		FND_SelDigit(FND_DIGIT_1);
		break;
	case 2:
		FND_DispDigit((num / 100) % 10, fndDPData & 0x04);
		FND_SelDigit(FND_DIGIT_2);
		break;
	case 3:
		FND_DispDigit((num / 1000) % 10, fndDPData & 0x08);
		FND_SelDigit(FND_DIGIT_3);
		break;
	}
}
