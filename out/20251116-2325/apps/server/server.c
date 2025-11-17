#include <microkit.h>
enum { CH_CLIENT = 1 };
void init(void){ microkit_dbg_puts("[server] start\n"); }
void notified(microkit_channel ch){ if (ch==CH_CLIENT) microkit_notify(CH_CLIENT); }
