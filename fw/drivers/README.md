/*
 * Copyright (c) 2026 nativechips.ai
 * Author: Mohamed Shalan (shalan@nativechips.ai)
 * License: Apache License 2.0
 */

# NC_SYSTICK Driver

## Scope

Phase-1 safe subset driver for the lightweight system tick timer:
- Basic init/config
- IRQ enable/clear APIs
- Optional callback dispatch helper

## Files

- `nc_systick_drv.h`: public driver API
- `nc_systick_drv.c`: implementation

## Dependencies

- Register header: `nc_systick/fw/nc_systick.h`
- Common driver headers: `nc_common/fw/drivers/common/`
  - `nc_drv_common.h`
  - `nc_drv_platform.h`

## Quick Start

```c
#include "nc_systick_drv.h"

static nc_systick_dev_t g_systick;

void systick_init(void) {
  nc_systick_config_t cfg = {
    .ctrl = NC_SYSTICK_CTRL_EN_Msk,
    .prescale = 0,
    .reload = 1000,
    .count = 1000
  };
  g_systick.lock_arg = NULL;
  (void)nc_systick_init(&g_systick, 0x4001E000u, &cfg);
}
```

## Core APIs

- Lifecycle:
  - `nc_systick_init`, `nc_systick_deinit`, `nc_systick_reset`
- IRQ:
  - `nc_systick_irq_enable`, `nc_systick_irq_status`, `nc_systick_irq_clear`
  - `nc_systick_set_callback`, `nc_systick_irq_handler`
- Control:
  - `nc_systick_enable`, `nc_systick_set_oneshot`
  - `nc_systick_set_prescale`, `nc_systick_set_reload`, `nc_systick_set_count`
  - `nc_systick_get_count`

<!-- FULL-API-START -->
## Full API Surface

Auto-synced from `nc_systick_drv.h`.

```c
nc_status_t nc_systick_init(nc_systick_dev_t *dev, uintptr_t base, const nc_systick_config_t *cfg);
nc_status_t nc_systick_deinit(nc_systick_dev_t *dev);
nc_status_t nc_systick_reset(nc_systick_dev_t *dev);
uint32_t nc_systick_get_id(const nc_systick_dev_t *dev);
uint32_t nc_systick_get_feature(const nc_systick_dev_t *dev);
nc_status_t nc_systick_enable(nc_systick_dev_t *dev, uint8_t enable);
nc_status_t nc_systick_irq_enable(nc_systick_dev_t *dev, uint8_t enable);
nc_status_t nc_systick_set_oneshot(nc_systick_dev_t *dev, uint8_t enable);
nc_status_t nc_systick_set_prescale(nc_systick_dev_t *dev, uint16_t prescale);
nc_status_t nc_systick_set_reload(nc_systick_dev_t *dev, uint32_t reload);
nc_status_t nc_systick_set_count(nc_systick_dev_t *dev, uint32_t count);
nc_status_t nc_systick_get_count(const nc_systick_dev_t *dev, uint32_t *count);
uint32_t nc_systick_irq_status(const nc_systick_dev_t *dev);
nc_status_t nc_systick_irq_clear(nc_systick_dev_t *dev, uint32_t mask);
nc_status_t nc_systick_set_callback(nc_systick_dev_t *dev, nc_irq_callback_t callback, void *callback_ctx);
uint32_t nc_systick_irq_handler(nc_systick_dev_t *dev);
```
