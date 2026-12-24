#include "vector_macros.h"
#include "trap.h"

int main(void) {
  RV64UV_CORE_GUARD();
  rv64uv_trap_init();

  unsigned int vtype = 1 << 31;

  __asm__ volatile (
      "li      t0, -1 \n"
      "vsetvl zero, zero, t0 \n"
  );

  asm volatile("vadd.vv v24, v8, v16");

  return 0;
}
