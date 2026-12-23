#include "main.h"

#include "gpio.h" // include our (basic) gpio library

int main(void) {
  SysTick_init() ;
  gpioToggleLed() ;

  return 0;
}

void _init(void) {;}
// Define a empty SystemInit function
void SystemInit() {;}
