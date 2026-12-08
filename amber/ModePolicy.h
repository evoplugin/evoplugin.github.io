#ifndef EVOLUTION_AMBER_MODE_POLICY_H
#define EVOLUTION_AMBER_MODE_POLICY_H
static inline unsigned EvoAmberMask(unsigned mask) { mask &= 7u; return mask ? mask : 1u; }
static inline int EvoAmberMode(int enabled, unsigned mask, int current) {
    if (!enabled) return 0;
    mask = EvoAmberMask(mask);
    if (current >= 0 && current < 3 && (mask & (1u << current))) return current;
    for (int i=0; i<3; i++) if (mask & (1u << i)) return i;
    return 0;
}
static inline int EvoAmberNextMode(int enabled, unsigned mask, int current) {
    if (!enabled) return 0;
    mask = EvoAmberMask(mask);
    current = EvoAmberMode(1, mask, current);
    for (int step=1; step<=3; step++) { int next=(current+step)%3; if(mask & (1u<<next)) return next; }
    return 0;
}
#endif
