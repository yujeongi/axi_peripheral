/*
 * SPI.h
 *
 *  Created on: 2026. 6. 27.
 *      Author: kccistc
 */

#ifndef SRC_HAL_SPI_SPI_H_
#define SRC_HAL_SPI_SPI_H_

#include <stdint.h>
#include "xparameters.h"
#include "../../common/delay/delay.h"

typedef struct {
	uint32_t SR;
	uint32_t TDR;
	uint32_t RDR;
	uint32_t CR;
} SPI_TypeDef_t;

#define SPI_BASEADDR XPAR_AXI_SPI_M_0_S00_AXI_BASEADDR
#define SPI0 ((SPI_TypeDef_t *)SPI_BASEADDR) // 구조체 포인터

void SPI_Init(SPI_TypeDef_t *SPI, uint8_t cpol, uint8_t cpha, uint32_t clk_div);
void SPI_Transmit(SPI_TypeDef_t *SPI, uint32_t data);
uint8_t SPI_Receive(SPI_TypeDef_t *SPI);


#endif /* SRC_HAL_SPI_SPI_H_ */
