#pragma once
#include <stdint.h>
#include <microkit.h>

#define LOG_VADDR   ((uintptr_t)0x00300000)
#define LOG_CAP     256

struct log_entry {
    uint64_t ticks;
    char     tag;       /* 'C' or 'S' */
    uint32_t value;
};

struct log_buf {
    volatile uint32_t head;           /* producer advances mod LOG_CAP */
    struct log_entry entries[LOG_CAP];
};

static inline uint64_t rd_cntvct(void){ uint64_t v; asm volatile("isb; mrs %0, cntvct_el0":"=r"(v)); return v; }
static inline uint64_t rd_cntfrq(void){ uint64_t f; asm volatile("mrs %0, cntfrq_el0":"=r"(f)); return f; }

static inline struct log_buf* L(void){ return (struct log_buf*)LOG_VADDR; }

static inline void log_append(char tag, uint32_t val){
    struct log_buf* lb = L();
    uint32_t i = lb->head % LOG_CAP;
    lb->entries[i].ticks = rd_cntvct();
    lb->entries[i].tag   = tag;
    lb->entries[i].value = val;
    asm volatile ("" ::: "memory");
    lb->head = (i + 1) % LOG_CAP;
}
