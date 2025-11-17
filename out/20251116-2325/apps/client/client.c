#include <microkit.h>
enum { CH_SERVER = 1 };
static unsigned iters, N; static int waiting;
void init(void){ microkit_dbg_puts("[client] start\n"); N=500; iters=0; waiting=0; microkit_notify(CH_SERVER); }
void notified(microkit_channel ch){
  if (ch != CH_SERVER) return;
  iters++; waiting=0;
  if (iters < N) microkit_notify(CH_SERVER);
  else microkit_dbg_puts("[client] done\n");
}
