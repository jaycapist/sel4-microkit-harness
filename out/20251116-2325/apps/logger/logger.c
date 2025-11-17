#include <microkit.h>
#include "../common/shared.h"

enum { CH_FROM_CLIENT = 1, CH_FROM_SERVER = 2 };
static uint32_t tail;
static uint64_t frq;

static void putu(unsigned long long x){
    char b[24]; int n=0; if(!x) b[n++]='0'; else { char t[24]; int k=0; while(x){ t[k++]='0'+(x%10); x/=10; } while(k--) b[n++]=t[k]; }
    b[n]=0; microkit_dbg_puts(b);
}

void init(void){
    frq = rd_cntfrq();
    L()->head = 0; tail = 0;
    microkit_dbg_puts("[logger] start\n");
}

static void drain(const char* src){
    struct log_buf* lb = L();
    uint32_t h = lb->head % LOG_CAP;
    while(tail != h){
        const struct log_entry* e = &lb->entries[tail];
        microkit_dbg_puts("[logger] "); microkit_dbg_puts(src);
        microkit_dbg_puts(": tag="); microkit_dbg_putc(e->tag);
        microkit_dbg_puts(" val="); putu(e->value);
        microkit_dbg_puts(" t(ns)~"); putu((unsigned long long)(e->ticks * 1000000000ull / frq));
        microkit_dbg_puts("\n");
        tail = (tail + 1) % LOG_CAP;
    }
}

void notified(microkit_channel ch){
    if (ch==CH_FROM_CLIENT) drain("client");
    else if (ch==CH_FROM_SERVER) drain("server");
}
