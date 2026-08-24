
/*
 * StopWatch.c
 *
 *  Created on: 2026. 6. 24.
 *      Author: kccistc
 */

#include "StopWatch.h"

stopWatch_e stopWatchState;
uint32_t counter;
uint32_t stopWatchLed;
uint32_t stopWatchStateLed;
stopWatch_t stopWatchTimeData;

uint8_t rx_data; // UART 'r', 'c'

void StopWatch_Init() {
	LED_Init();
	FND_Init();
	Button_Init();
	SPI_Init(SPI0, 0, 0, 4); // cpol, cpha, clk_div

	stopWatchState = STOP;
	counter = 0;
	stopWatchLed = 0x01;
	stopWatchStateLed = 0;
	rx_data = 0;

	stopWatchTimeData.hour = 0;
	stopWatchTimeData.min = 0;
	stopWatchTimeData.sec = 0;
	stopWatchTimeData.msec = 0;
}

void StopWatch_Excute() {

	StopWatch_RunTime();
	StopWatch_ControlState();
	StopWatch_DispWatch();

}

void StopWatch_DispWatch() {
	if (stopWatchTimeData.msec % 10 < 5) { // 0.05초
		FND_SetDP(FND_DIGIT_1, FND_DP_ON);
	} else {
		FND_SetDP(FND_DIGIT_1, FND_DP_OFF);
	}

	if (stopWatchTimeData.msec < 50) { // 0.5초
		FND_SetDP(FND_DIGIT_3, FND_DP_ON);
	} else {
		FND_SetDP(FND_DIGIT_3, FND_DP_OFF);
	}

	FND_SetNum(
			(stopWatchTimeData.min % 10 * 1000) + (stopWatchTimeData.sec * 10)
					+ (stopWatchTimeData.msec / 10 % 10));

	StopWatch_ControlLed();
}

void StopWatch_ControlState() {
	switch (stopWatchState) { // FSM
	case STOP:
		if (Button_GetState(&hbtnRunStop) == ACT_PUSHED) {
			stopWatchState = RUN;
		} else if (Button_GetState(&hbtnClear) == ACT_PUSHED) {
			stopWatchState = CLEAR;
		} else if (Button_GetState(&hbtnSend) == ACT_PUSHED) {
			uint8_t high_byte = (stopWatchTimeData.min % 10 << 4)
					| (stopWatchTimeData.sec / 10);
			uint8_t low_byte = (stopWatchTimeData.sec % 10 << 4)
					| (stopWatchTimeData.msec / 10);
			SPI_Transmit(SPI0, low_byte);
			slave_sw = SPI_Receive(SPI0);
			LED_WritePort8(LED_HIGH_GPIO, slave_sw);
			delay_ms(50);
			SPI_Transmit(SPI0, high_byte);
			delay_ms(50);
		} else if (rx_data == 'r') {
			rx_data = 0; // 중복 실행 방지
			stopWatchState = RUN; // 'r' 수신 -> RUN으로 전환
		}
		else if (rx_data == 'c') {
			rx_data = 0;
			stopWatchState = CLEAR; // UART 'c' 수신 -> CLEAR로 전환
		}
		break;
	case RUN:
		if (Button_GetState(&hbtnRunStop) == ACT_PUSHED) {
			stopWatchState = STOP;
		} else if (rx_data == 'r') {
			rx_data = 0; // clear
			stopWatchState = STOP; // UART 'r' 수신 -> STOP으로 전환
		}
		break;
	case CLEAR:
		stopWatchState = STOP;
		StopWatch_ClearTime();
		break;
	default:
		stopWatchState = STOP;
		break;
	}
}

void StopWatch_ClearTime() {
	stopWatchTimeData.msec = 0;
	stopWatchTimeData.sec = 0;
	stopWatchTimeData.min = 0;
	stopWatchTimeData.hour = 0;
}

// 시간 1단위 증가 - msec->sec->min->hour 순으로 올림처리
void StopWatch_IncTime() {
	if (stopWatchTimeData.msec == 99) {
		stopWatchTimeData.msec = 0;
	} else {
		stopWatchTimeData.msec++;
		return; // msec 증가로 끝, 상위 단위 건드리지 않음.
	}

	if (stopWatchTimeData.sec == 59) {
		stopWatchTimeData.sec = 0;
	} else {
		stopWatchTimeData.sec++;
		return;
	}

	if (stopWatchTimeData.min == 59) {
		stopWatchTimeData.min = 0;
	} else {
		stopWatchTimeData.min++;
		return;
	}

	if (stopWatchTimeData.hour == 23) {
		stopWatchTimeData.hour = 0;
	} else {
		stopWatchTimeData.hour++;
		return;
	}
}

void StopWatch_RunTime() {
	static uint32_t prevTime = 0; // 이전 호출 시각 저장 (static: 함수 종료 후에도 유지)
	uint32_t curTime = millis(); // 현재 시각 (ms 단위)

	if (curTime - prevTime < 10)
		return;
	prevTime = curTime;

	if (stopWatchState == RUN) {
		counter++;
		StopWatch_IncTime();
	}
}

void StopWatch_ControlLed() {
	switch (stopWatchState) { // FSM
	case STOP:
		StopWatch_StopLed();
		break;
	case RUN:
		StopWatch_RunLed();
		break;
	case CLEAR:
		StopWatch_ClearLed();
		break;
	default:
		break;
	}
}


void StopWatch_RunLed() {
	static uint32_t prevTime = 0;
	uint32_t curTime = millis();

	if (curTime - prevTime < 100)
		return;
	prevTime = curTime;

	stopWatchLed = (stopWatchLed << 1) | (stopWatchLed >> 7);
	LED_WritePort8(LED_LOW_GPIO, stopWatchLed);
}

void StopWatch_StopLed() {
	//stopWatchStateLed |= (1 << STOP_STATE_LED);
	//stopWatchStateLed &= ~(1 << RUN_STATE_LED);
	//LED_WritePort8(LED_HIGH_GPIO, stopWatchStateLed);
}

void StopWatch_ClearLed() {
	stopWatchLed = 0x01;
	LED_WritePort8(LED_LOW_GPIO, stopWatchLed);
}
