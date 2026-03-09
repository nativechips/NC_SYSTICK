/*
 * Copyright (c) 2026 nativechips.ai
 * Author: Mohamed Shalan (shalan@nativechips.ai)
 * License: Apache License 2.0
 *
 * nc_systick - Lightweight system tick timer Firmware Header
 */

#ifndef NC_SYSTICK_H
#define NC_SYSTICK_H

#include <stdint.h>

#ifndef __I
#define __I  volatile const
#endif
#ifndef __O
#define __O  volatile
#endif
#ifndef __IO
#define __IO volatile
#endif

/* Register Offsets */
#define NC_SYSTICK_CTRL_OFFSET     0x000
#define NC_SYSTICK_PRESCALE_OFFSET 0x004
#define NC_SYSTICK_RELOAD_OFFSET   0x008
#define NC_SYSTICK_COUNT_OFFSET    0x00C
#define NC_SYSTICK_RIS_OFFSET      0x010
#define NC_SYSTICK_ICR_OFFSET      0x014

/* CTRL bits */
#define NC_SYSTICK_CTRL_EN_Pos      0
#define NC_SYSTICK_CTRL_EN_Msk      (0x00000001u)
#define NC_SYSTICK_CTRL_IRQEN_Pos   1
#define NC_SYSTICK_CTRL_IRQEN_Msk   (0x00000002u)
#define NC_SYSTICK_CTRL_ONESHOT_Pos 2
#define NC_SYSTICK_CTRL_ONESHOT_Msk (0x00000004u)

/* RIS/ICR */
#define NC_SYSTICK_RIS_TICK_Pos 0
#define NC_SYSTICK_RIS_TICK_Msk (0x00000001u)

#define NC_SYSTICK_ICR_TICK_Pos 0
#define NC_SYSTICK_ICR_TICK_Msk (0x00000001u)

typedef struct {
  __IO uint32_t CTRL;     /* 0x000: Control */
  __IO uint32_t PRESCALE; /* 0x004: Prescaler */
  __IO uint32_t RELOAD;   /* 0x008: Reload */
  __IO uint32_t COUNT;    /* 0x00C: Count */
  __I  uint32_t RIS;      /* 0x010: Raw interrupt status */
  __O  uint32_t ICR;      /* 0x014: Interrupt clear */
} NC_SYSTICK_TypeDef;

#endif /* NC_SYSTICK_H */
