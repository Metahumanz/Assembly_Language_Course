#include <stdio.h>
#include <dos.h>

/* Original INT 4 handler */
void (__interrupt __far *old_int4)(void);

/* Overflow flag */
volatile int overflowed = 0;

/* Custom interrupt service routine */
void __interrupt __far overflow_isr(void)
{
    overflowed = 1;
}

/* Inline assembly */
int add_with_into(int a, int b);

#pragma aux add_with_into = \
    "add ax, bx" \
    "into" \
    parm [ax] [bx] \
    value [ax] \
    modify exact [ax];

/* Test signed 16-bit addition */
void test_add(int a, int b)
{
    int result;

    overflowed = 0;

    printf("%d + %d\n", a, b);

    result = add_with_into(a, b);

    if (overflowed)
    {
        printf("ERROR: Signed overflow!\n");
        printf("INT 4 handler executed.\n");
        printf("Raw result: %04XH\n",
               (unsigned int)result);
    }
    else
    {
        printf("Result: %d\n", result);
        printf("No overflow.\n");
    }

    printf("\n");
}

int main(void)
{
    /* Save original interrupt vector */
    old_int4 = _dos_getvect(4);

    /* Install custom interrupt handler */
    _dos_setvect(4, overflow_isr);

    printf("Custom INT 4 handler installed.\n\n");

    test_add(100, 200);
    test_add(30000, 10000);
    test_add(-30000, -10000);
    test_add(-1, 1);

    /* Restore original interrupt vector */
    _dos_setvect(4, old_int4);

    printf("Original INT 4 handler restored.\n");

    return 0;
}
