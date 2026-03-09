<!--
Copyright (c) 2026 nativechips.ai
Author: Mohamed Shalan (shalan@nativechips.ai)
License: Apache License 2.0
-->
# nc_systick Datasheet

## Document Information
- **IP Name**: nc_systick
- **Version**: 1.0
- **IP ID (RTL)**: 64
- **Author/Owner**: Mohamed Shalan (shalan@nativechips.ai)
- **Status**: In Development
- **License**: Apache License 2.0
- **Last Updated**: 2026-02-25

### Revision History
| Version | Date | Author | Notes |
|---|---|---|---|
| 1.0 | 2026-02-25 | Mohamed Shalan (shalan@nativechips.ai) | Initial release |

### Document Conventions
- All signals are active-high unless explicitly noted (e.g., `*_n`).
- Timing values are in ns unless stated otherwise.
- Bit numbering uses `[MSB:LSB]` with bit 0 as LSB.

### References
- RTL: `rtl/`
- Register Map: `nc_systick.reg.yaml`
- Testbench: `tb/`
- Driver: `fw/drivers/`

---

## Table of Contents

1. [Overview](#1-overview)
2. [Key Features](#2-key-features)
3. [Functional Description](#3-functional-description)
4. [Register Map](#4-register-map)
5. [Interrupt Operation](#5-interrupt-operation)
6. [Programming Guide](#6-programming-guide)
7. [Timing Diagrams](#7-timing-diagrams)
8. [Application Notes](#8-application-notes)
9. [Electrical Characteristics](#9-electrical-characteristics)
10. [Package Information](#10-package-information)
11. [Revision History](#11-revision-history)

---

## 1. Overview

The nc_systick is a System Tick Timer IP core designed for Cortex-M0+ microcontrollers and embedded systems. It provides a simple, efficient timing reference for real-time operating systems (RTOS), periodic task scheduling, delay generation, and watchdog timeout monitoring.

### 1.1 Target Applications

- RTOS system tick generation
- Periodic task scheduling
- Watchdog timeout monitoring
- Delay/timeout generation
- Event counting and timing
- Benchmarking and performance measurement
- Heartbeat LED blinking

### 1.2 Key Benefits

- **Simple Interface**: Minimal register set for easy configuration
- **Flexible Timing**: 16-bit prescaler enables wide range of periods
- **Low Overhead**: Single interrupt source for minimal ISR complexity
- **Power Efficient**: Can be stopped when not needed via EN bit
- **Deterministic**: Fixed latency from underflow to interrupt
- **Compact**: Small silicon footprint suitable for resource-constrained designs
- **MCU Compliant**: Standard APB3 interface for easy integration

---

## 2. Key Features

### 2.1 Counter Features

- **32-bit down-counter**: Full 32-bit count range (0 to 4,294,967,295)
- **Auto-reload capability**: Automatic reload from RELOAD register on underflow
- **Programmable initial value**: COUNT register can be written directly
- **Real-time read**: COUNT register provides current counter value

### 2.2 Prescaler Features

- **16-bit programmable prescaler**: Divide PCLK by 1 to 65,536
- **Effective timer period**: Up to 2^48 PCLK cycles (years at typical frequencies)
- **Zero overhead**: Prescaler runs in parallel with main counter

### 2.3 Operating Modes

- **Periodic mode**: Counter automatically reloads and continues (default)
- **One-shot mode**: Counter stops after reaching zero

### 2.4 Interrupt Features

- **Underflow interrupt**: Triggered when counter transitions from 0 to reload value
- **Level-sensitive output**: IRQ remains asserted until cleared by software
- **Individual enable control**: IRQ_EN bit masks interrupt output
- **Write-1-to-clear**: Simple interrupt acknowledgment via ICR register

### 2.5 System Integration

- **APB3 slave interface**: Standard AMBA protocol
- **12-bit address space**: 4KB register region
- **32-bit data width**: Standard MCU peripheral
- **Zero wait-state**: PREADY always high for fast register access

---

## 3. Functional Description

### 3.1 Block Diagram

```
                        ┌─────────────────────────────────────────────┐
                        │            nc_systick Timer Core            │
                        │                                             │
    APB3 Bus            │  ┌──────────┐        ┌─────────────────┐   │
    ────────────────────┼─►│   APB3   │        │  Register File   │   │
    PADDR[11:0]         │  │Interface │◄──────►│  CTRL, PRESCALE, │   │
    PWDATA[31:0]        │  └──────────┘        │  RELOAD, COUNT,  │   │
    PRDATA[31:0]        │        │             │  RIS, ICR        │   │
    PSEL/PENABLE        │        │             └────────┬────────┘   │
                        │        │                      │            │
                        │        │         ┌────────────▼────────┐   │
                        │        │         │   16-bit Prescaler  │   │
                        │        │         │   (Clock Divider)   │   │
                        │        │         └────────────┬────────┘   │
                        │        │                      │            │
                        │        │         ┌────────────▼────────┐   │
                        │        │         │   32-bit Down       │   │
                        │        │         │   Counter           │   │
                        │        │         │   ┌───────────────┐ │   │
                        │        │         │   │  COUNT[31:0]  │ │   │
                        │        │         │   └───────────────┘ │   │
                        │        │         └────────────┬────────┘   │
                        │        │                      │            │
                        │        │         ┌────────────▼────────┐   │
    IRQ Output          │        │         │  Underflow Detector │   │
    ────────────────────┼────────┼────────►│  + IRQ Generator    │   │
                        │        │         └─────────────────────┘   │
                        │                                             │
                        └─────────────────────────────────────────────┘
```

### 3.2 Counter Operation

The nc_systick operates as a down-counter with the following behavior:

#### 3.2.1 Basic Operation

1. **Initialization**:
   - Write desired reload value to RELOAD register
   - Optionally write initial count to COUNT register (or it loads from RELOAD)
   - Configure CTRL register (enable, mode, interrupt enable)

2. **Counting**:
   - When EN=1, counter decrements on each prescaler tick
   - Prescaler divides PCLK by (PRESCALE + 1)
   - Counter transitions: N, N-1, N-2, ..., 1, 0, RELOAD, RELOAD-1, ...

3. **Underflow**:
   - When counter transitions from 0, underflow event occurs
   - In periodic mode: Counter reloads from RELOAD register
   - In one-shot mode: Counter stops (EN remains 1, but counting halts)
   - IRQ flag set in RIS register

#### 3.2.2 Counter Timing

```
Effective Timer Clock = PCLK / (PRESCALE + 1)

Time Period = RELOAD × (PRESCALE + 1) / PCLK

Example (PCLK = 50 MHz):
  PRESCALE = 4999    → Timer clock = 10 kHz (period = 100 us)
  RELOAD = 1000      → Timer period = 100 ms
```

### 3.3 Prescaler Operation

The 16-bit prescaler provides clock division:

| PRESCALE Value | Division Factor | Timer Clock (50 MHz PCLK) |
|----------------|-----------------|---------------------------|
| 0 | 1 | 50 MHz |
| 1 | 2 | 25 MHz |
| 9 | 10 | 5 MHz |
| 49 | 50 | 1 MHz |
| 499 | 500 | 100 kHz |
| 4999 | 5000 | 10 kHz |
| 49999 | 50000 | 1 kHz |
| 65535 | 65536 | 763 Hz |

### 3.4 Operating Modes

#### Periodic Mode (ONESHOT = 0)

```
COUNT:  5 → 4 → 3 → 2 → 1 → 0 → 5 → 4 → 3 → 2 → 1 → 0 → 5 → ...
                              ↑                         ↑
                           IRQ fires                  IRQ fires
                         (auto-reload)              (auto-reload)
```

- Counter automatically reloads from RELOAD register on underflow
- Continuous operation until EN=0
- IRQ fires on each underflow (if IRQ_EN=1)

#### One-shot Mode (ONESHOT = 1)

```
COUNT:  5 → 4 → 3 → 2 → 1 → 0 → [STOP]
                              ↑
                           IRQ fires
                         (counter halts)
```

- Counter stops after reaching zero
- Must reload COUNT and re-enable for another cycle
- Useful for single-shot delays and timeouts

### 3.5 Counter Value Read/Write

The COUNT register provides direct access to the counter:

- **Read**: Returns current counter value (can be read while counting)
- **Write**: Sets counter to specific value (can be written while enabled)

**Note**: Writing COUNT while counter is running will immediately update the value. For predictable behavior, write COUNT before setting EN=1.

---

## 4. Register Map

### 4.1 Register Address Map

| Address Offset | Register Name | Access | Reset Value | Description |
|----------------|---------------|--------|-------------|-------------|
| 0x000 | CTRL | RW | 0x00000000 | Control Register |
| 0x004 | PRESCALE | RW | 0x00000000 | Prescaler Value |
| 0x008 | RELOAD | RW | 0x00000000 | Auto-reload Value |
| 0x00C | COUNT | RW | 0x00000000 | Current Counter Value |
| 0x010 | RIS | RO | 0x00000000 | Raw Interrupt Status |
| 0x014 | ICR | WO | 0x00000000 | Interrupt Clear |
| 0xFF8 | FEATURE | RO | 0x00001020 | Feature Register |
| 0xFFC | ID | RO | 0x53595354 | Peripheral ID ("SYST") |

### 4.2 Register Descriptions

#### 4.2.1 CTRL - Control Register (Offset 0x000)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [0] | EN | RW | 0 | Timer Enable. 0=Disabled, 1=Enabled |
| [1] | IRQ_EN | RW | 0 | Interrupt Enable. 0=Disabled, 1=Enabled |
| [2] | ONESHOT | RW | 0 | One-shot Mode. 0=Periodic, 1=One-shot |
| [31:3] | RESERVED | RO | 0 | Reserved bits (read as 0) |

**Field Descriptions:**

- **EN (Enable)**:
  - 0: Counter halted, prescaler reset
  - 1: Counter enabled, begins counting from current COUNT value

- **IRQ_EN (Interrupt Enable)**:
  - 0: IRQ output masked (always 0)
  - 1: IRQ output reflects RIS[0] status

- **ONESHOT (One-shot Mode)**:
  - 0: Periodic mode - counter reloads on underflow
  - 1: One-shot mode - counter stops on underflow

#### 4.2.2 PRESCALE - Prescaler Register (Offset 0x004)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [15:0] | PRESCALE | RW | 0 | Prescaler divisor value (0-65535) |
| [31:16] | RESERVED | RO | 0 | Reserved bits (read as 0) |

**Prescaler Formula:**

```
Timer Clock = PCLK / (PRESCALE + 1)

Where:
  PRESCALE = 0:     Division by 1 (no prescaling)
  PRESCALE = 1:     Division by 2
  PRESCALE = 65535: Division by 65536
```

#### 4.2.3 RELOAD - Auto-reload Register (Offset 0x008)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [31:0] | RELOAD | RW | 0 | Counter reload value (32-bit) |

**Reload Behavior:**

- On counter underflow (transition from 0):
  - Periodic mode: COUNT <- RELOAD
  - One-shot mode: Counter stops

- Reload value of 0 results in:
  - Periodic mode: Maximum period (0 -> 0xFFFFFFFF -> 0xFFFFFFFE -> ...)
  - Special case: Use 0 for maximum possible delay

#### 4.2.4 COUNT - Counter Register (Offset 0x00C)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [31:0] | COUNT | RW | 0 | Current counter value (read/write) |

**Read Operation:**
- Returns current counter value
- Can be read at any time (including while counting)
- Value changes on timer clock edges

**Write Operation:**
- Sets counter to specified value
- Takes effect immediately
- Can be written while counter is enabled

#### 4.2.5 RIS - Raw Interrupt Status (Offset 0x010)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [0] | IRQ | RO | 0 | Interrupt flag (set when counter underflows) |
| [31:1] | RESERVED | RO | 0 | Reserved bits (read as 0) |

**Interrupt Flag Behavior:**

- Set to 1 when counter underflows (transitions from 0)
- Remains 1 until cleared by writing to ICR
- IRQ output = RIS[0] AND IRQ_EN (from CTRL)

#### 4.2.6 ICR - Interrupt Clear Register (Offset 0x014)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [0] | CLEAR | W1C | 0 | Write 1 to clear interrupt flag |
| [31:1] | RESERVED | WO | 0 | Reserved bits |

**Clear Operation:**

- Writing 1 to bit 0 clears RIS[0]
- Writing 0 has no effect
- Reading returns 0 (write-only register)

#### 4.2.7 FEATURE - Feature Register (Offset 0xFF8)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [7:0] | COUNTER_WIDTH | RO | 32 | Counter width in bits |
| [15:8] | PRESCALER_WIDTH | RO | 16 | Prescaler width in bits |
| [31:16] | RESERVED | RO | 0 | Reserved for future features |

**Feature Values:**

| Field | Value | Description |
|-------|-------|-------------|
| COUNTER_WIDTH | 32 | 32-bit counter (max count = 0xFFFFFFFF) |
| PRESCALER_WIDTH | 16 | 16-bit prescaler (max division = 65536) |

#### 4.2.8 ID - Peripheral ID Register (Offset 0xFFC)

| Bits | Field | Access | Reset | Description |
|------|-------|--------|-------|-------------|
| [31:0] | ID | RO | 0x53595354 | ASCII "SYST" identifier |

**ID Value:**

- Hex: 0x53595354
- ASCII: "SYST" (S=0x53, Y=0x59, S=0x53, T=0x54)
- Used for peripheral identification and discovery

---

## 5. Interrupt Operation

### 5.1 Interrupt Generation

The nc_systick generates a single interrupt source:

| Interrupt | Trigger Condition | RIS Bit |
|-----------|-------------------|---------|
| Underflow | Counter transitions from 0 | [0] |

### 5.2 Interrupt Flow

```
1. Counter underflow occurs (COUNT transitions from 0)
                      │
                      ▼
2. RIS[0] set to 1
                      │
                      ▼
3. If CTRL.IRQ_EN = 1:
   - IRQ output asserted (goes high)
                      │
                      ▼
4. Processor enters ISR
                      │
                      ▼
5. ISR clears interrupt:
   - Write 1 to ICR[0]
                      │
                      ▼
6. RIS[0] cleared to 0
                      │
                      ▼
7. IRQ output deasserted (goes low)
```

### 5.3 Level-Sensitive Behavior

The IRQ output is level-sensitive:

- **IRQ = RIS[0] AND IRQ_EN**
- IRQ remains asserted while RIS[0]=1 and IRQ_EN=1
- Clearing RIS via ICR immediately deasserts IRQ
- If interrupt condition occurs again, IRQ reasserts

### 5.4 Interrupt Latency

| Parameter | Min | Typ | Max | Unit |
|-----------|-----|-----|-----|------|
| Underflow to RIS set | - | 1 | 1 | PCLK cycles |
| RIS set to IRQ asserted | - | 1 | 2 | PCLK cycles |
| ICR write to IRQ deassert | - | 1 | 2 | PCLK cycles |

---

## 6. Programming Guide

### 6.1 Initialization Sequence

**Basic Timer Setup:**

```c
// Define base address
#define SYSTICK_BASE    0x4001E000

// Register structure
typedef struct {
    volatile uint32_t CTRL;      // 0x000
    volatile uint32_t PRESCALE;  // 0x004
    volatile uint32_t RELOAD;    // 0x008
    volatile uint32_t COUNT;     // 0x00C
    volatile uint32_t RIS;       // 0x010
    volatile uint32_t ICR;       // 0x014
    uint32_t reserved[1016];     // 0x018 - 0xFF7
    volatile uint32_t FEATURE;   // 0xFF8
    volatile uint32_t ID;        // 0xFFC
} systick_t;

#define SYSTICK ((systick_t*)SYSTICK_BASE)

// Initialize for 1ms system tick (50 MHz PCLK)
// Timer clock = 50MHz / 50000 = 1kHz (1ms period)
// RELOAD = 0 for single prescaler period
void systick_init_1ms(void) {
    // Disable timer during configuration
    SYSTICK->CTRL = 0;

    // Set prescaler for 1kHz (1ms tick)
    // PCLK / (PRESCALE + 1) = 1kHz
    // PRESCALE = 50000 - 1 = 49999
    SYSTICK->PRESCALE = 49999;

    // Set reload value (0 = divide by 1 more)
    // With PRESCALE=49999, each tick is 1ms
    // RELOAD=0 gives us 1ms period
    SYSTICK->RELOAD = 0;

    // Initialize counter
    SYSTICK->COUNT = SYSTICK->RELOAD;

    // Clear any pending interrupt
    SYSTICK->ICR = 1;

    // Enable timer with interrupt (periodic mode)
    SYSTICK->CTRL = (1 << 0) |  // EN = 1
                    (1 << 1);   // IRQ_EN = 1
}
```

### 6.2 Periodic Timer Example

**1 Hz Heartbeat (1 second period):**

```c
// Configure for 1 second period at 50 MHz PCLK
void systick_1hz_init(void) {
    SYSTICK->CTRL = 0;              // Disable

    // Prescaler: 50MHz / 50000 = 1kHz
    SYSTICK->PRESCALE = 49999;

    // Reload: 1000 ticks × 1ms = 1 second
    SYSTICK->RELOAD = 999;

    SYSTICK->COUNT = SYSTICK->RELOAD;
    SYSTICK->ICR = 1;               // Clear pending

    // Enable with interrupt
    SYSTICK->CTRL = (1 << 0) |      // EN
                    (1 << 1);       // IRQ_EN
}

// Interrupt handler
volatile uint32_t systick_counter = 0;

void systick_isr(void) {
    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;           // Clear interrupt
        systick_counter++;          // Increment counter
        // Toggle LED, update RTOS tick, etc.
    }
}
```

**RTOS System Tick (1 kHz, 1ms period):**

```c
#define RTOS_TICK_RATE_HZ    1000

void systick_rtos_init(void) {
    uint32_t pclk_freq = 50000000;  // 50 MHz
    uint32_t div = pclk_freq / RTOS_TICK_RATE_HZ;

    SYSTICK->CTRL = 0;
    SYSTICK->PRESCALE = div - 1;    // Divide to 1kHz
    SYSTICK->RELOAD = 0;            // Single period
    SYSTICK->COUNT = SYSTICK->RELOAD;
    SYSTICK->ICR = 1;
    SYSTICK->CTRL = (1 << 0) | (1 << 1);
}
```

### 6.3 One-Shot Timer Example

**Single Delay Generation:**

```c
// Configure one-shot delay (100ms at 50MHz)
void systick_oneshot_100ms(void) {
    SYSTICK->CTRL = 0;              // Disable

    // Prescaler: 50MHz / 10000 = 5kHz (0.2ms per tick)
    SYSTICK->PRESCALE = 9999;

    // Reload: 500 ticks × 0.2ms = 100ms
    SYSTICK->RELOAD = 499;

    SYSTICK->COUNT = SYSTICK->RELOAD;
    SYSTICK->ICR = 1;

    // Enable in one-shot mode with interrupt
    SYSTICK->CTRL = (1 << 0) |      // EN
                    (1 << 1) |      // IRQ_EN
                    (1 << 2);       // ONESHOT
}

void systick_oneshot_isr(void) {
    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;
        // Delay elapsed - take action
        process_timeout();
    }
}
```

**Blocking Delay (No Interrupt):**

```c
// Blocking delay in milliseconds
void delay_ms(uint32_t ms) {
    // Calculate reload value for 1ms ticks
    uint32_t ticks_per_ms = 50000;  // 50MHz / 50000 = 1kHz

    SYSTICK->CTRL = 0;
    SYSTICK->PRESCALE = ticks_per_ms - 1;
    SYSTICK->RELOAD = ms - 1;
    SYSTICK->COUNT = SYSTICK->RELOAD;
    SYSTICK->ICR = 1;

    // One-shot mode, no interrupt
    SYSTICK->CTRL = (1 << 0) | (1 << 2);

    // Wait for completion (poll RIS)
    while (!(SYSTICK->RIS & 1));

    SYSTICK->CTRL = 0;  // Disable
    SYSTICK->ICR = 1;   // Clear flag
}
```

### 6.4 Interrupt-Driven Operation

**Complete Interrupt Example:**

```c
#include <stdint.h>

#define SYSTICK_BASE    0x4001E000
#define SYSTICK         ((systick_t*)SYSTICK_BASE)

// Callback type
typedef void (*systick_callback_t)(void);

static systick_callback_t systick_callback = NULL;
static volatile uint32_t systick_millis = 0;

// Initialize with callback
void systick_init(uint32_t period_ms, systick_callback_t callback) {
    uint32_t pclk = 50000000;  // 50 MHz
    uint32_t ticks = (pclk / 1000) * period_ms;

    // Calculate optimal prescaler and reload
    uint32_t prescale, reload;
    if (ticks <= 65536) {
        prescale = ticks - 1;
        reload = 0;
    } else if (ticks <= 65536 * 65536) {
        prescale = 65535;
        reload = (ticks / 65536) - 1;
    } else {
        // Maximum period configuration
        prescale = 65535;
        reload = 0xFFFFFFFF;
    }

    SYSTICK->CTRL = 0;
    SYSTICK->PRESCALE = prescale;
    SYSTICK->RELOAD = reload;
    SYSTICK->COUNT = reload;
    SYSTICK->ICR = 1;

    systick_callback = callback;

    // Enable with interrupt (periodic)
    SYSTICK->CTRL = (1 << 0) | (1 << 1);
}

// Get milliseconds since start
uint32_t systick_get_millis(void) {
    return systick_millis;
}

// ISR
void SysTick_Handler(void) {
    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;
        systick_millis++;

        if (systick_callback) {
            systick_callback();
        }
    }
}
```

### 6.5 Reading Counter Value

**Real-time Counter Read:**

```c
// Get remaining time until next tick
uint32_t systick_get_remaining(void) {
    return SYSTICK->COUNT;
}

// Get elapsed time in current period
uint32_t systick_get_elapsed(void) {
    return SYSTICK->RELOAD - SYSTICK->COUNT;
}

// Calculate time to next event
uint32_t time_to_next_tick_us(void) {
    uint32_t prescale = SYSTICK->PRESCALE + 1;
    uint32_t count = SYSTICK->COUNT + 1;
    uint32_t pclk = 50000000;

    return (count * prescale * 1000000ULL) / pclk;
}
```

### 6.6 Dynamic Reconfiguration

**Changing Period at Runtime:**

```c
void systick_set_period_ms(uint32_t period_ms) {
    uint32_t was_enabled = SYSTICK->CTRL & 1;

    // Disable during reconfiguration
    SYSTICK->CTRL = 0;

    // Calculate new values
    uint32_t ticks = 50000 * period_ms;  // 50MHz / 1000 × period

    if (ticks <= 65536) {
        SYSTICK->PRESCALE = ticks - 1;
        SYSTICK->RELOAD = 0;
    } else {
        SYSTICK->PRESCALE = 65535;
        SYSTICK->RELOAD = (ticks / 65536) - 1;
    }

    SYSTICK->COUNT = SYSTICK->RELOAD;
    SYSTICK->ICR = 1;

    // Restore enable state
    if (was_enabled) {
        SYSTICK->CTRL = (1 << 0) | (1 << 1);
    }
}
```

---

## 7. Timing Diagrams

### 7.1 Periodic Mode Operation

```
PCLK       _│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_

Prescaler  ═══════════<  50000 ticks  >═════════════════════════
Tick                  │                              │

COUNT      ═══╤ 5 ╤═══╤ 4 ╤═══╤ 3 ╤═══╤ 2 ╤═══╤ 1 ╤═══╤ 0 ╤═══╤ 5 ╤═══
              │       │       │       │       │       │       │
              │       │       │       │       │       ▼       │
              │       │       │       │       │   Underflow   │
              │       │       │       │       │       │       │

RIS[0]     ════════════════════════════════════════╤═══════════╤═══
                                                  │           │
IRQ        ════════════════════════════════════════╤___________╤═══
           (if IRQ_EN=1)                           │           │
                                                  │   ISR     │
ICR        ════════════════════════════════════════╤═1═╤═══════════
                                              ▲   │   │   ▲
                                              │   │   │   │
                                              │   └───┘   Auto-reload
                                              │   Clear   from RELOAD
                                           Underflow
```

### 7.2 One-Shot Mode Operation

```
PCLK       _│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_

COUNT      ═══╤ 3 ╤═══╤ 2 ╤═══╤ 1 ╤═══╤ 0 ╤═════════════════════════
              │       │       │       │       │
              │       │       │       │       ▼
              │       │       │       │   Underflow
              │       │       │       │       │
              │       │       │       │       Counter STOPPED

RIS[0]     ══════════════════════════════════╤════════════════════════

IRQ        ══════════════════════════════════╤________________________
           (if IRQ_EN=1)

CTRL.EN    ══════════════════════════════════╤════════════════════════
           (remains 1, but counter stopped)         │
                                                     ▼
                                           Software must reload
                                           COUNT and/or clear ONESHOT
```

### 7.3 Prescaler Operation

```
PCLK       _│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_│‾│_
           │   │   │   │   │   │   │   │   │
PRESCALE=3 │   │   │   │   │   │   │   │   │
(div by 4) │   │   │   │   │   │   │   │   │

Prescaler  ═══╤ 0 ╤═══╤ 1 ╤═══╤ 2 ╤═══╤ 3 ╤═══╤ 0 ╤═══╤ 1 ╤═══╤ 2 ╤═══
Counter        │                       │               │
Tick           ▼                       ▼               ▼
               │                       │               │

COUNT       ═══════════════════╤ N ╤═══════════════════╤N-1╤═══════════

Timer Clock Period = PCLK × (PRESCALE + 1) = PCLK × 4
```

### 7.4 APB3 Register Access

**Write Transaction:**

```
PCLK       ──┐  ┐  ┐  ┐  ┐  ┐──
            └─┘  └─┘  └─┘  └─┘

PSEL       ─────┐              ┌─────
                └──────────────┘

PENABLE    ───────────┐        ┌─────
                        └────────┘

PWRITE    ─────┐              ┌─────
                └──────────────┘

PADDR     ═════╪══════════════╪═════
                │   0x000     │    (CTRL)
PWDATA    ═════╪══════════════╪═════
                │   0x00000003│    (EN=1, IRQ_EN=1)

PREADY    ──────────────────────────  (always high)
```

**Read Transaction:**

```
PCLK       ──┐  ┐  ┐  ┐  ┐  ┐──
            └─┘  └─┘  └─┘  └─┘

PSEL       ─────┐              ┌─────
                └──────────────┘

PENABLE    ───────────┐        ┌─────
                        └────────┘

PWRITE    ──────────────────────────  (low = read)

PADDR     ═════╪══════════════╪═════
                │   0x00C     │    (COUNT)

PRDATA    ══════════════╪═════╪═════
                        │0x100│     (COUNT = 256)

PREADY    ──────────────────────────  (always high)
```

### 7.5 Interrupt Timing

```
Counter    ═══╤ 1 ╤═══╤ 0 ╤═══╤RELOAD╤═══════════════════════
              │       │       │
              │       │       ▼
              │       │   Underflow
              │       │       │

RIS[0]     ══════════════════╤═══════════════════════════════════════
                                │
                                │   (remains set until cleared)
                                │

IRQ        ══════════════════╤───────────────────────────────────────
           (if IRQ_EN=1)         │
                                  │
                                  ▼
                           ╔══════════════╗
                           ║    ISR       ║
                           ║              ║
                           ║  ICR = 1     ║
                           ╚══════════════╝
                                  │
                                  ▼
RIS[0]     ════════════════════════════════╤═════════════════════════
                                           │
IRQ        ═───────────────────────────────┘
           (deasserted)
```

---

## 8. Application Notes

### 8.1 Typical Configuration Examples

**Common Timer Configurations (50 MHz PCLK):**

| Target Period | PRESCALE | RELOAD | Notes |
|---------------|----------|--------|-------|
| 1 us | 49 | 0 | 1 MHz timer |
| 10 us | 499 | 0 | 100 kHz timer |
| 100 us | 4999 | 0 | 10 kHz timer |
| 1 ms | 49999 | 0 | 1 kHz (common RTOS tick) |
| 10 ms | 49999 | 9 | 100 Hz |
| 100 ms | 49999 | 99 | 10 Hz |
| 1 s | 49999 | 999 | 1 Hz heartbeat |
| 10 s | 49999 | 9999 | Slow timer |
| 1 min | 62499 | 47999 | 60 second timeout |

### 8.2 Maximum Timer Period

```
Maximum Period = (2^16 × 2^32) / PCLK
               = 2^48 / PCLK

At PCLK = 50 MHz:
  Maximum Period = 2^48 / (50 × 10^6)
                 = 281,474,976,710,656 / 50,000,000
                 = 5,629,499,534 seconds
                 = 178 years
```

### 8.3 Prescaler vs Reload Trade-offs

For a given target period, multiple PRESCALE/RELOAD combinations may work:

**Example: 1 second period at 50 MHz**

| PRESCALE | Timer Clock | RELOAD | Resolution | Notes |
|----------|-------------|--------|------------|-------|
| 49999 | 1 kHz | 999 | 1 ms | Best for RTOS |
| 4999 | 10 kHz | 9999 | 100 us | Finer resolution |
| 499 | 100 kHz | 99999 | 10 us | High precision |

**Guidelines:**
- Use larger PRESCALE for coarser resolution, lower power
- Use smaller PRESCALE for finer timing resolution
- Balance between resolution and overflow frequency

### 8.4 RTOS Integration

**FreeRTOS Port Example:**

```c
#include "FreeRTOS.h"
#include "task.h"

#define configTICK_RATE_HZ    1000

void vPortSetupTimerInterrupt(void) {
    uint32_t pclk = SystemCoreClock;  // e.g., 50 MHz
    uint32_t div = pclk / configTICK_RATE_HZ;

    SYSTICK->CTRL = 0;
    SYSTICK->PRESCALE = div - 1;
    SYSTICK->RELOAD = 0;
    SYSTICK->COUNT = 0;
    SYSTICK->ICR = 1;

    // Enable periodic mode with interrupt
    SYSTICK->CTRL = (1 << 0) | (1 << 1);

    NVIC_EnableIRQ(SysTick_IRQn);
}

void SysTick_Handler(void) {
    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;

        // Call FreeRTOS tick handler
        if (xTaskIncrementTick() != pdFALSE) {
            vPortSetInterruptMask();
            taskYIELD();
        }
    }
}
```

### 8.5 Watchdog Timeout Monitoring

```c
#define WATCHDOG_TIMEOUT_MS    5000

static volatile uint32_t last_tick = 0;

void systick_init_watchdog(void) {
    // 1ms tick
    systick_init_periodic(1);

    last_tick = systick_get_millis();
}

void watchdog_kick(void) {
    last_tick = systick_get_millis();
}

void systick_isr(void) {
    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;
        systick_millis++;

        // Check watchdog
        if ((systick_millis - last_tick) > WATCHDOG_TIMEOUT_MS) {
            // Watchdog timeout - system not responding
            system_reset();
        }
    }
}
```

### 8.6 Precision Timing Measurement

```c
// Measure execution time of a function
uint32_t measure_function_time(void (*func)(void)) {
    // Configure for maximum resolution
    SYSTICK->CTRL = 0;
    SYSTICK->PRESCALE = 0;      // Full PCLK speed
    SYSTICK->RELOAD = 0xFFFFFFFF;
    SYSTICK->COUNT = 0xFFFFFFFF;
    SYSTICK->ICR = 1;
    SYSTICK->CTRL = (1 << 0);   // Enable, no interrupt

    // Execute function
    func();

    // Calculate elapsed time
    uint32_t elapsed = 0xFFFFFFFF - SYSTICK->COUNT;

    SYSTICK->CTRL = 0;  // Disable

    // Convert to microseconds (assuming 50 MHz PCLK)
    return elapsed / 50;
}
```

### 8.7 Multi-Rate Task Scheduling

```c
#define TASK_1MS_ID    0
#define TASK_10MS_ID   1
#define TASK_100MS_ID  2

static uint8_t task_flags[3] = {0};

void systick_scheduler_init(void) {
    // 1ms base tick
    systick_init_periodic(1);
}

void systick_isr(void) {
    static uint8_t counter_10ms = 0;
    static uint8_t counter_100ms = 0;

    if (SYSTICK->RIS & 1) {
        SYSTICK->ICR = 1;

        // 1ms task
        task_flags[TASK_1MS_ID] = 1;

        // 10ms task
        if (++counter_10ms >= 10) {
            counter_10ms = 0;
            task_flags[TASK_10MS_ID] = 1;
        }

        // 100ms task
        if (++counter_100ms >= 100) {
            counter_100ms = 0;
            task_flags[TASK_100MS_ID] = 1;
        }
    }
}

void main_loop(void) {
    while (1) {
        if (task_flags[TASK_1MS_ID]) {
            task_flags[TASK_1MS_ID] = 0;
            task_1ms();
        }
        if (task_flags[TASK_10MS_ID]) {
            task_flags[TASK_10MS_ID] = 0;
            task_10ms();
        }
        if (task_flags[TASK_100MS_ID]) {
            task_flags[TASK_100MS_ID] = 0;
            task_100ms();
        }
        __WFI();  // Wait for interrupt
    }
}
```

---

## 9. Electrical Characteristics

### 9.1 Absolute Maximum Ratings

| Parameter | Rating | Unit | Notes |
|-----------|--------|------|-------|
| Supply Voltage (VDD) | -0.5 to +1.95 | V | Beyond operating range |
| Input Voltage | -0.5 to VDD+0.5 | V | All digital inputs |
| Operating Temperature | -40 to +125 | C | Commercial/Industrial |
| Storage Temperature | -65 to +150 | C | Non-operating |
| Junction Temperature | -40 to +150 | C | Die temperature |

**Warning:** Stresses beyond absolute maximum ratings may cause permanent damage.

### 9.2 Recommended Operating Conditions

| Parameter | Min | Typ | Max | Unit | Notes |
|-----------|-----|-----|-----|------|-------|
| Supply Voltage (VDD) | 1.62 | 1.80 | 1.98 | V | +/-10% tolerance |
| Operating Temperature | -40 | 25 | 125 | C | Commercial/Industrial |
| PCLK Frequency (APB) | DC | 50 | 100 | MHz | See timing specs |

### 9.3 Performance Specifications (Placeholder)

*Synthesis results will be populated after PPA analysis.*

| Corner | Temperature | Voltage | Max Frequency | WNS | Notes |
|--------|-------------|---------|---------------|-----|-------|
| TT (Typical) | 25 C | 1.8V | TBD | TBD | Nominal conditions |
| SS (Slow) | 100 C | 1.6V | TBD | TBD | Worst-case corner |

### 9.4 Power Consumption (Placeholder)

*Power analysis results will be populated after synthesis.*

| Corner | Total Power | Internal | Switching | Leakage | Notes |
|--------|-------------|----------|-----------|---------|-------|
| TT (25C, 1.8V) | TBD | TBD | TBD | TBD | Nominal |
| SS (100C, 1.6V) | TBD | TBD | TBD | TBD | Slow corner |

### 9.5 Area (Placeholder)

*Area results will be populated after synthesis.*

| Metric | Value | Unit | Notes |
|--------|-------|------|-------|
| Cell Count | TBD | cells | TBD |
| Chip Area | TBD | um2 | TBD |
| Technology | sky130_fd_sc_hd | - | 130nm HD |

### 9.6 DC Electrical Characteristics

Based on sky130 process specifications.

| Parameter | Symbol | Min | Typ | Max | Unit | Conditions |
|-----------|--------|-----|-----|-----|------|------------|
| Input High Voltage | VIH | 0.7xVDD | - | VDD | V | CMOS input |
| Input Low Voltage | VIL | 0 | - | 0.3xVDD | V | CMOS input |
| Output High Voltage | VOH | 0.8xVDD | - | VDD | V | IOH = -2mA |
| Output Low Voltage | VOL | 0 | - | 0.2xVDD | V | IOL = 2mA |
| Input Leakage Current | IIL | - | +/-0.1 | +/-10 | uA | All inputs |

### 9.7 AC Electrical Characteristics

#### APB3 Interface Timing

| Parameter | Symbol | Min | Typ | Max | Unit | Notes |
|-----------|--------|-----|-----|-----|------|-------|
| PCLK Frequency | fPCLK | DC | 50 | 100 | MHz | See timing specs |
| PCLK Cycle Time | tPCLK | 10 | 20 | - | ns | 1/fPCLK |
| PADDR Setup Time | tAS | 2 | - | - | ns | Before PSEL |
| PWDATA Setup Time | tDS | 2 | - | - | ns | Before PENABLE |
| PRDATA Valid Time | tDV | - | - | 5 | ns | After PCLK rise |
| PREADY Setup Time | tRS | 1 | - | - | ns | Before PCLK rise |

---

## 10. Package Information

### 10.1 RTL Deliverables

```
nc_systick/
├── rtl/
│   └── nc_systick.v           # Top-level timer module
├── nc_systick.yaml            # IP specification
├── nc_systick.reg.yaml        # Register map specification
├── fw/
│   └── drivers/
│       ├── nc_systick_drv.h   # Driver header
│       └── nc_systick_drv.c   # Driver implementation
├── tb/
│   └── test_nc_systick.py     # Cocotb testbench
└── docs/
    └── datasheet.md           # This document
```

### 10.2 Signal Interface

#### APB3 Slave Interface

| Pin Name | Direction | Width | Type | Description |
|----------|-----------|-------|------|-------------|
| PCLK | Input | 1 | Clock | APB clock (also serves as timer reference) |
| PRESETn | Input | 1 | Reset | APB reset (active low, asynchronous) |
| PADDR[11:0] | Input | 12 | Address | APB byte-aligned address |
| PSEL | Input | 1 | Control | APB slave select (active high) |
| PENABLE | Input | 1 | Control | APB enable (2nd cycle of transfer) |
| PWRITE | Input | 1 | Control | APB write direction (1=write, 0=read) |
| PWDATA[31:0] | Input | 32 | Data | APB write data |
| PRDATA[31:0] | Output | 32 | Data | APB read data |
| PREADY | Output | 1 | Status | APB ready (always 1, zero wait-state) |
| PSLVERR | Output | 1 | Status | APB slave error (always 0) |

#### Interrupt Interface

| Pin Name | Direction | Width | Type | Description |
|----------|-----------|-------|------|-------------|
| IRQ | Output | 1 | Interrupt | Interrupt request (level-sensitive, active-high) |

### 10.3 Technology Support

**Currently Supported:**
- SkyWater 130nm (sky130_fd_sc_hd)
- Synthesis tools: Yosys, OpenSTA

**Porting to Other Technologies:**
- RTL is technology-independent
- No technology-specific macros
- Easy to port to any CMOS process

---

## 11. Revision History

| Version | Date | Description | Author |
|---------|------|-------------|--------|
| 1.0 | 2026-02-25 | Initial release | Mohamed Shalan |

**Changes in v1.0:**
- Initial release
- Complete RTL implementation
- Full register map specification
- Complete documentation set

---

## Contact Information

**NativeChips.ai**
Email: shalan@nativechips.ai
Web: https://nativechips.ai
License: Apache License 2.0

---

**Document Control**

- **Document ID**: nc_systick_ds_v1.0
- **Classification**: Public
- **Distribution**: Unrestricted
- **Document Version**: 1.0

---

*This datasheet provides complete technical specifications for the nc_systick IP core. For additional information about integration, verification, or customization, please contact NativeChips.ai technical support.*
