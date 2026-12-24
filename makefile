# Define directories
CORE_DIR = ./core
DRIVERS_DIR = ./drivers
LIB_DIR = ./lib
BUILD_DIR = ./build

# Define target location
TARGET = $(BUILD_DIR)/test

# Define the linker script location
LD_SCRIPT = $(shell find $(CORE_DIR) -name *.ld)

# Define the startup file location
STARTUP = $(shell find $(CORE_DIR) -name *.s)

# Define the chip architecture
MCU_SPEC = cortex-m3
#FPU_SPEC = fpv4-sp-d16

# Add the 'core' directory to the directories where to search for the include directories 
ifneq (,$(wildcard $(CORE_DIR)))
	DIRS += $(CORE_DIR)
endif

# If there is a 'drivers' directory, add it to the directories to search for the include directories
ifneq (,$(wildcard $(DRIVERS_DIR)))
    DIRS += $(DRIVERS_DIR)
endif

# If there is a 'lib' directory, add it to the directories to search for the include directories
ifneq (,$(wildcard $(LIB_DIR)))
    DIRS += $(LIB_DIR)
endif

# Define include directories (directories containing .h and .hpp files)
INC_DIRS = $(shell find $(DIRS) -type d -exec sh -c 'ls -1 "{}"/*.h > /dev/null 2>&1' \; -print)
INC_DIRS += $(shell find $(DIRS) -type d -exec sh -c 'ls -1 "{}"/*.hpp > /dev/null 2>&1' \; -print)

# Define include flags
INC_DIRS_FLAG = $(addprefix -I, $(INC_DIRS))

# Define source files location
C_SRCS = $(shell find $(CORE_DIR) $(DRIVERS_DIR) $(LIB_DIR) -name '*.c')
CPP_SRCS = $(shell find $(CORE_DIR) $(DRIVERS_DIR) $(LIB_DIR) -name '*.cpp')

# Toolchain definitions (ARM bare metal defaults)
TOOLCHAIN = /usr
CPP = $(TOOLCHAIN)/bin/arm-none-eabi-g++
AS  = $(TOOLCHAIN)/bin/arm-none-eabi-gcc
LD  = $(TOOLCHAIN)/bin/arm-none-eabi-ld
OC  = $(TOOLCHAIN)/bin/arm-none-eabi-objcopy
OD  = $(TOOLCHAIN)/bin/arm-none-eabi-objdump
OS  = $(TOOLCHAIN)/bin/arm-none-eabi-size

# Assembly directives.
ASFLAGS += -mcpu=$(MCU_SPEC)
ASFLAGS += -mthumb
ASFLAGS += -c
ASFLAGS += -Og
ASFLAGS += -Wall
ASFLAGS += -fmessage-length=0 # сообщения об ошибках не переносятся а пишутся в одну строку

# --- архитектура ядра ---
BASEFLAGS += -mcpu=$(MCU_SPEC)
BASEFLAGS += -mthumb
#BASEFLAGS += -march=armv7e-m
#BASEFLAGS += -mfloat-abi=hard
#BASEFLAGS += -mfpu=$(FPU_SPEC)

# --- диагностика и отладка ---
BASEFLAGS += -Wall
BASEFLAGS += -Wextra
BASEFLAGS += -g3
BASEFLAGS += -Og

# --- компоновка кода ---
#BASEFLAGS += -fno-inline
BASEFLAGS += -fmessage-length=0
BASEFLAGS += -fno-common        # в GCC 10+ поведение по умолчанию, но явное лучше
BASEFLAGS += -ffunction-sections -fdata-sections



# C and C++ compilation directives
# --- отсечь дорогие части C++ в bare-metal ---
CPPFLAGS += -fno-exceptions     # раскрутка исключений не нужна: ловить их некому
CPPFLAGS += -fno-rtti           # таблицы типов — расход флеша впустую
CPPFLAGS += -fno-use-cxa-atexit # деструкторы статических объектов: без __cxa_atexit
CPPFLAGS += -fno-threadsafe-statics  # без блокировок вокруг локальных static

# --- язык и предупрежения ---
CPPFLAGS += -std=c++11
#CPPFLAGS += -Woverloaded-virtual
#CPPFLAGS += -Wnon-virtual-dtor
#CPPFLAGS += -Wold-style-cast    # споры о вкусе, но в embedded часто включают

CPPFLAGS += $(INC_DIRS_FLAG)

# --- язык ---
CFLAGS += -std=c11

# --- предупреждения, существующие только в C ---
#CFLAGS += -Wstrict-prototypes
#CFLAGS += -Wmissing-prototypes
#CFLAGS += -Wnested-externs
#CFLAGS += -Wold-style-definition
CFLAGS += $(INC_DIRS_FLAG)

# Linker directives.
LSCRIPT = $(LD_SCRIPT)
LFLAGS += -mcpu=$(MCU_SPEC)
LFLAGS += -mthumb
#LFLAGS += -mfloat-abi=hard
#LFLAGS += -mfpu=$(FPU_SPEC)
LFLAGS += -Wall
#LFLAGS += -march=armv7e-m
LFLAGS += --static # в микроконтроллеров не может быть динамических в памяти
LFLAGS += --specs=nosys.specs # использовать пустую реализацию системных вызовов ??
LFLAGS += -nostdlib # Uncomment in order NOT to include the standard library
LFLAGS += -Wl,-Map=$(TARGET).map # сделать файл с описанием в каких секциях памяти что располагается
LFLAGS += -lgcc
LFLAGS += -Wl,--gc-sections # выкинуть все секции на которых нет ссылок
LFLAGS += -Wl,--print-memory-usage
LFLAGS += -Wl,-L./ld
LFLAGS += -lc
LFLAGS += -nostartfiles # не использовать стандартный стартапов файлов т.к. используется ld startup
LFLAGS += -T$(LSCRIPT)

# If there is at least one startup file, define the correponding object(s) location
ifneq ($(STARTUP),)
	OBJS += $(addprefix $(BUILD_DIR)/, $(STARTUP:.s=.o))
endif

# If there is at least one C file, define the correponding object(s) location
ifneq ($(C_SRCS),)
	OBJS += $(addprefix $(BUILD_DIR)/, $(C_SRCS:.c=.o))
endif

# If there is at least one C++ file, define the correponding object(s) location
ifneq ($(CPP_SRCS),)
	OBJS += $(addprefix $(BUILD_DIR)/, $(CPP_SRCS:.cpp=.o))
endif

# Define the rm command according to the OS
ifeq ($(OS),Windows_NT)
  RM = cmd /C del /Q /F
else
  RM = rm -f
endif

# Entry point of the makefile
.PHONY: all
all: $(TARGET).bin 

$(BUILD_DIR)/%.o: %.s
	@mkdir -p $(dir $@)
	$(AS) -x assembler-with-cpp $(ASFLAGS) $< -o $@
#в discovery нет arm режим
#	$(CPP) -c $(CPPFLAGS) $< -o $@





$(BUILD_DIR)/%.o: %.c
	mkdir -p $(dir $@)
	$(AS) -c $(BASEFLAGS) $(CFLAGS) $< -o $@

$(BUILD_DIR)/%.o: %.cpp
	mkdir -p $(dir $@)
	$(CPP) -c $(BASEFLAGS) $(CPPFLAGS) $< -o $@

$(TARGET).elf: $(OBJS)
	@mkdir -p $(dir $@)
	$(CPP) $^ $(LFLAGS) -o $@

$(TARGET).bin: $(TARGET).elf
	@mkdir -p $(dir $@)
	$(OC) -S -O binary $< $@

# Clean the project and rebuild it
.PHONY: fromscratch
fromscratch: clean $(TARGET).bin

# Clean the project
.PHONY: clean
clean:
	rm -rf $(BUILD_DIR)

# Enter debug mode using gdb
.PHONY: debug
debug:
	st-util&
	arm-none-eabi-gdb -ex="target extended-remote : 4242" $(TARGET).elf
	pidof ../tools/st-util | xargs kill

# Flash the code into the board
.PHONY: flash
flash:
	st-flash --reset write $(TARGET).bin 0x08000000
