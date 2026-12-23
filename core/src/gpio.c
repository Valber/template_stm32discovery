#include "gpio.h"

#define STM32F100xB // Define the STM32 used BEFORE INCLUDING THE LIBRARY
#include "stm32f1xx.h" // Include the STM32 library

// Define the spin (delay) function
static inline void spin(volatile uint32_t count)
{
  while (count--) asm("nop"); // Run the 'nop' assembler operation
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
      //GPIOA->ODR |= GPIO_ODR_OD5 ; // Turn pin 5 of GPIOA on
      GPIOC->BSRR = GPIO_BSRR_BS9;  /* установить PC9 — светодиод горит */
      spin(999999) ; // Add some delay
      //GPIOA->ODR &= ~GPIO_ODR_OD5 ; // Turn pin 5 of GPIOA off
      GPIOC->BSRR = GPIO_BSRR_BR9;   /* сбросить PC9 — светодиод погас */
      spin(999999) ; //Add some delay
    }
}
