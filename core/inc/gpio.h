#ifndef __GPIO_H__
#define __GPIO_H__
#include <stdint.h>

void SysTick_init();
void delayMs(uint32_t millisec);

void gpioToggleLed() ;

#endif
