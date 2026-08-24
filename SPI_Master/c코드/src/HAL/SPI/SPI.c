/*
 * SPI.c
 *
 *  Created on: 2026. 6. 27.
 *      Author: kccistc
 */

#include "SPI.h"

void SPI_Init(SPI_TypeDef_t *SPI, uint8_t cpol, uint8_t cpha, uint32_t clk_div) {
	SPI->CR = ((uint32_t) clk_div << 8) | (cpha << 2) | (cpol << 1) | (1 << 3);
}
void SPI_Transmit(SPI_TypeDef_t *SPI, uint32_t data) {
	while (SPI->SR & (1 << 0));
	SPI->TDR = (uint32_t) data;
	SPI->CR = SPI->CR | (1 << 0); // start bit
	delay_ms(1);
	while (!(SPI->SR & (1 << 1))); // wait done signal
	//while (SPI->SR & (1<<0)); // uart busy signal
}
uint8_t SPI_Receive(SPI_TypeDef_t *SPI) {
	return (uint8_t) (SPI->RDR);
}

