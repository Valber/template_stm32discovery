#include "gpio.h"

#define STM32F100xB // Define the STM32 used BEFORE INCLUDING THE LIBRARY
#include "stm32f1xx.h" // Include the STM32 library


void SysTick_init(void){
  // SysTick встроенный 8МГц генератор AHB шины
  SysTick->LOAD = 8000 - 1;     /* 8000/(8*10^6) = 1*10^-3 = 1мс */
  // Без создания прерываний по срабатыванию счетчика
  SET_BIT(SysTick->CTRL, SysTick_CTRL_CLKSOURCE_Msk|SysTick_CTRL_ENABLE_Msk);  
  // Внешнее тактирование задается в RCC
}


void delayMs(uint32_t millisec){
  SysTick->VAL = 0;
  for(uint32_t i=0; i < millisec; i++){
    while(!READ_BIT(SysTick->CTRL,SysTick_CTRL_COUNTFLAG_Msk)){ __asm__("nop");}
  }
}


void gpioToggleLed()
{        
  /* 1. Включаем тактирование порта GPIOC (шина APB2) */
  RCC->APB2ENR |= RCC_APB2ENR_IOPCEN;

  /* 2. Настраиваем PC9 на выход, push-pull, 2 МГц:
     биты MODE9 = 10 (output, 2 MHz), CNF9 = 00 (push-pull) */
  GPIOC->CRH &= ~(GPIO_CRH_MODE9 | GPIO_CRH_CNF9);
  GPIOC->CRH |=  GPIO_CRH_MODE9_1;   /* MODE9 = 10 */

  for (;;) // Infinite loop
    {
      GPIOC->BSRR = GPIO_BSRR_BS9;  /* установить PC9 — светодиод горит */
      delayMs(5000);		    /* 5c задержки */
      GPIOC->BSRR = GPIO_BSRR_BR9; /* сбросить PC9 — светодиод погас */
      delayMs(5000);		    /* 5c задержки */
    }
}
