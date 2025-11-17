#include <microkit.h>
void init(void){ microkit_dbg_puts("[hello] init()\n"); }
void notified(microkit_channel ch){ (void)ch; }
