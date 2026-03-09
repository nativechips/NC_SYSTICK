/*
 * Copyright (c) 2026 nativechips.ai
 * Author: Mohamed Shalan (shalan@nativechips.ai)
 * License: Apache License 2.0
 */

#ifndef NC_SYSTICK_DRV_H
#define NC_SYSTICK_DRV_H

#include <stdint.h>

#include "../nc_systick.h"
#include "nc_drv_common.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
  uint32_t ctrl;
  uint16_t prescale;
  uint32_t reload;
  uint32_t count;
} nc_systick_config_t;

typedef struct {
  NC_SYSTICK_TypeDef *regs;
  void *lock_arg;
  nc_irq_callback_t callback;
  void *callback_ctx;
} nc_systick_dev_t;

nc_status_t nc_systick_init(nc_systick_dev_t *dev, uintptr_t base,
                            const nc_systick_config_t *cfg);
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

nc_status_t nc_systick_set_callback(nc_systick_dev_t *dev,
                                    nc_irq_callback_t callback,
                                    void *callback_ctx);
uint32_t nc_systick_irq_handler(nc_systick_dev_t *dev);

#ifdef __cplusplus
}
#endif

#endif /* NC_SYSTICK_DRV_H */
