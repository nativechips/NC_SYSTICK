<!--
Copyright (c) 2026 nativechips.ai
Author: Mohamed Shalan (shalan@nativechips.ai)
License: Apache License 2.0
-->

# nc_systick - System Tick Timer

## Overview

The nc_systick is a lightweight system tick timer IP core designed for Cortex-M0+ microcontrollers and embedded systems. It provides a simple 32-bit down-counter with a 16-bit programmable prescaler, configurable auto-reload, one-shot mode, and interrupt generation. This timer is ideal for RTOS system tick generation, periodic task scheduling, watchdog timeout monitoring, and general delay/timeout generation.

## Key Features

- 32-bit down-counter with auto-reload capability
- 16-bit programmable prescaler (divide by 1 to 65,536)
- Configurable reload value for flexible timing periods
- Interrupt generation on counter underflow
- One-shot or periodic operating modes
- Level-sensitive interrupt output with write-1-to-clear
- APB3 slave interface for register access
- Standard 4-register interrupt model (RIS, ICR)

## Quick Start

```bash
# Run verification
make -C nc_systick verify

# Run synthesis + PPA
make -C nc_systick ppa

# Run gate-level verification
make -C nc_systick verify-synth
```

## Configuration Example: 1Hz Interrupt

```c
// Configure for 1 second period at 50 MHz PCLK
#define SYSTICK_BASE  0x4001E000

void systick_1hz_init(void) {
    // Disable timer during configuration
    SYSTICK->CTRL = 0;

    // Prescaler: 50MHz / 50000 = 1kHz
    SYSTICK->PRESCALE = 49999;

    // Reload: 1000 ticks × 1ms = 1 second
    SYSTICK->RELOAD = 999;

    // Initialize counter
    SYSTICK->COUNT = SYSTICK->RELOAD;

    // Clear any pending interrupt
    SYSTICK->ICR = 1;

    // Enable timer with interrupt (periodic mode)
    SYSTICK->CTRL = (1 << 0) |  // EN = 1
                    (1 << 1);   // IRQ_EN = 1
}

// Interrupt handler
void systick_isr(void) {
    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;    // Clear interrupt
        // Handle 1Hz tick (toggle LED, update RTC, etc.)
    }
}
```

## Register Summary

| Offset | Register | Access | Reset | Description |
|--------|----------|--------|-------|-------------|
| 0x000 | CTRL | RW | 0x00000000 | Control Register (EN, IRQ_EN, ONESHOT) |
| 0x004 | PRESCALE | RW | 0x00000000 | Prescaler Value (16-bit divisor) |
| 0x008 | RELOAD | RW | 0x00000000 | Auto-reload Value (32-bit) |
| 0x00C | COUNT | RW | 0x00000000 | Current Counter Value |
| 0x010 | RIS | RO | 0x00000000 | Raw Interrupt Status |
| 0x014 | ICR | WO | 0x00000000 | Interrupt Clear (write-1-to-clear) |
| 0xFF8 | FEATURE | RO | 0x00001020 | Feature Register |
| 0xFFC | ID | RO | 0x53595354 | Peripheral ID ("SYST") |

### Control Register (CTRL)

| Bit | Field | Description |
|-----|-------|-------------|
| [0] | EN | Timer Enable (0=Disabled, 1=Enabled) |
| [1] | IRQ_EN | Interrupt Enable (0=Disabled, 1=Enabled) |
| [2] | ONESHOT | One-shot Mode (0=Periodic, 1=One-shot) |

### Timing Calculation

```
Timer Clock = PCLK / (PRESCALE + 1)
Period (seconds) = (RELOAD + 1) × (PRESCALE + 1) / PCLK

Example (50 MHz PCLK):
  PRESCALE = 49999  → Timer clock = 1 kHz
  RELOAD = 999      → Period = 1 second
```

## Driver Usage

```c
#include "nc_systick_drv.h"

static nc_systick_dev_t g_systick;

void systick_init_1khz(void) {
    nc_systick_config_t cfg = {
        .ctrl = NC_SYSTICK_CTRL_EN_Msk | NC_SYSTICK_CTRL_IRQ_EN_Msk,
        .prescale = 49999,    // 50MHz / 50000 = 1kHz
        .reload = 0,          // Single prescaler period = 1ms
        .count = 0
    };

    g_systick.lock_arg = NULL;
    nc_systick_init(&g_systick, 0x4001E000u, &cfg);
}

// Interrupt handler with callback
uint32_t systick_irq_handler(void) {
    return nc_systick_irq_handler(&g_systick);
}
```

## Specifications

| Parameter | Value |
|-----------|-------|
| Counter Width | 32-bit |
| Prescaler Width | 16-bit |
| Operating Modes | Periodic, One-shot |
| Bus Interface | APB3 |
| Address Width | 12-bit |
| Data Width | 32-bit |
| Interrupt Type | Level-sensitive |

## File Structure

```
nc_systick/
├── rtl/                    # RTL sources
│   └── nc_systick.v        # Top-level module
├── tb/                     # Testbenches
│   └── tb_nc_systick.sv    # SystemVerilog testbench
├── docs/                   # Documentation
│   └── datasheet.md        # Complete IP specification
├── fw/                     # Firmware
│   ├── nc_systick.h        # Register definitions
│   └── drivers/            # Driver files
│       ├── README.md       # Driver documentation
│       ├── nc_systick_drv.h
│       └── nc_systick_drv.c
├── nc_systick.yaml         # IP metadata
└── nc_systick.reg.yaml     # Register map
```

## Documentation

| Document | Description |
|----------|-------------|
| [Datasheet](docs/datasheet.md) | Complete IP specification |
| [Register Map](nc_systick.reg.yaml) | Register definitions |
| [Driver README](fw/drivers/README.md) | Driver API documentation |

## License

Apache License 2.0

Copyright (c) 2026 nativechips.ai
