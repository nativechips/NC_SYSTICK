/*
 * Copyright (c) 2026 nativechips.ai
 * Author: Mohamed Shalan (shalan@nativechips.ai)
 * License: Apache License 2.0
 */

#include "nc_systick_drv.h"

static int nc_systick_is_valid(const nc_systick_dev_t *dev) {
  return ((dev != NULL) && (dev->regs != NULL)) ? 1 : 0;
}

static uint32_t nc_systick_ctrl_mask(uint32_t ctrl) {
  return (ctrl & (NC_SYSTICK_CTRL_EN_Msk | NC_SYSTICK_CTRL_IRQEN_Msk |
                  NC_SYSTICK_CTRL_ONESHOT_Msk));
}

nc_status_t nc_systick_init(nc_systick_dev_t *dev, uintptr_t base,
                            const nc_systick_config_t *cfg) {
  if ((dev == NULL) || (base == 0u)) {
    return NC_EINVAL;
  }

  dev->regs = (NC_SYSTICK_TypeDef *)base;
  dev->callback = NULL;
  dev->callback_ctx = NULL;

  nc_lock(dev->lock_arg);
  if (cfg != NULL) {
    dev->regs->PRESCALE = (uint32_t)cfg->prescale;
    dev->regs->RELOAD = cfg->reload;
    dev->regs->COUNT = cfg->count;
    dev->regs->CTRL = nc_systick_ctrl_mask(cfg->ctrl);
  } else {
    dev->regs->CTRL = 0u;
    dev->regs->PRESCALE = 0u;
    dev->regs->RELOAD = 0u;
    dev->regs->COUNT = 0u;
  }
  dev->regs->ICR = NC_SYSTICK_ICR_TICK_Msk;
  nc_unlock(dev->lock_arg);
  return NC_OK;
}

nc_status_t nc_systick_deinit(nc_systick_dev_t *dev) {
  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  nc_lock(dev->lock_arg);
  dev->regs->CTRL = 0u;
  dev->regs->ICR = NC_SYSTICK_ICR_TICK_Msk;
  nc_unlock(dev->lock_arg);
  return NC_OK;
}

nc_status_t nc_systick_reset(nc_systick_dev_t *dev) {
  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  nc_lock(dev->lock_arg);
  dev->regs->CTRL = 0u;
  dev->regs->PRESCALE = 0u;
  dev->regs->RELOAD = 0u;
  dev->regs->COUNT = 0u;
  dev->regs->ICR = NC_SYSTICK_ICR_TICK_Msk;
  nc_unlock(dev->lock_arg);
  return NC_OK;
}

uint32_t nc_systick_get_id(const nc_systick_dev_t *dev) {
  (void)dev;
  return 0u;
}

uint32_t nc_systick_get_feature(const nc_systick_dev_t *dev) {
  (void)dev;
  return 0u;
}

nc_status_t nc_systick_enable(nc_systick_dev_t *dev, uint8_t enable) {
  uint32_t ctrl;

  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  ctrl = dev->regs->CTRL;
  if (enable != 0u) {
    ctrl |= NC_SYSTICK_CTRL_EN_Msk;
  } else {
    ctrl &= ~NC_SYSTICK_CTRL_EN_Msk;
  }
  dev->regs->CTRL = nc_systick_ctrl_mask(ctrl);
  return NC_OK;
}

nc_status_t nc_systick_irq_enable(nc_systick_dev_t *dev, uint8_t enable) {
  uint32_t ctrl;

  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  ctrl = dev->regs->CTRL;
  if (enable != 0u) {
    ctrl |= NC_SYSTICK_CTRL_IRQEN_Msk;
  } else {
    ctrl &= ~NC_SYSTICK_CTRL_IRQEN_Msk;
  }
  dev->regs->CTRL = nc_systick_ctrl_mask(ctrl);
  return NC_OK;
}

nc_status_t nc_systick_set_oneshot(nc_systick_dev_t *dev, uint8_t enable) {
  uint32_t ctrl;

  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  ctrl = dev->regs->CTRL;
  if (enable != 0u) {
    ctrl |= NC_SYSTICK_CTRL_ONESHOT_Msk;
  } else {
    ctrl &= ~NC_SYSTICK_CTRL_ONESHOT_Msk;
  }
  dev->regs->CTRL = nc_systick_ctrl_mask(ctrl);
  return NC_OK;
}

nc_status_t nc_systick_set_prescale(nc_systick_dev_t *dev, uint16_t prescale) {
  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  dev->regs->PRESCALE = (uint32_t)prescale;
  return NC_OK;
}

nc_status_t nc_systick_set_reload(nc_systick_dev_t *dev, uint32_t reload) {
  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  dev->regs->RELOAD = reload;
  return NC_OK;
}

nc_status_t nc_systick_set_count(nc_systick_dev_t *dev, uint32_t count) {
  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  dev->regs->COUNT = count;
  return NC_OK;
}

nc_status_t nc_systick_get_count(const nc_systick_dev_t *dev, uint32_t *count) {
  if ((!nc_systick_is_valid(dev)) || (count == NULL)) {
    return NC_EINVAL;
  }

  *count = dev->regs->COUNT;
  return NC_OK;
}

uint32_t nc_systick_irq_status(const nc_systick_dev_t *dev) {
  if (!nc_systick_is_valid(dev)) {
    return 0u;
  }

  return (dev->regs->RIS & NC_SYSTICK_RIS_TICK_Msk);
}

nc_status_t nc_systick_irq_clear(nc_systick_dev_t *dev, uint32_t mask) {
  if (!nc_systick_is_valid(dev)) {
    return NC_EINVAL;
  }

  dev->regs->ICR = (mask & NC_SYSTICK_ICR_TICK_Msk);
  return NC_OK;
}

nc_status_t nc_systick_set_callback(nc_systick_dev_t *dev,
                                    nc_irq_callback_t callback,
                                    void *callback_ctx) {
  if (dev == NULL) {
    return NC_EINVAL;
  }

  dev->callback = callback;
  dev->callback_ctx = callback_ctx;
  return NC_OK;
}

uint32_t nc_systick_irq_handler(nc_systick_dev_t *dev) {
  uint32_t pending;
  nc_irq_callback_t cb;
  void *ctx;

  if (!nc_systick_is_valid(dev)) {
    return 0u;
  }

  pending = dev->regs->RIS & NC_SYSTICK_RIS_TICK_Msk;
  if (pending == 0u) {
    return 0u;
  }

  dev->regs->ICR = pending;
  cb = dev->callback;
  ctx = dev->callback_ctx;
  if (cb != NULL) {
    cb(ctx, pending);
  }

  return pending;
}
