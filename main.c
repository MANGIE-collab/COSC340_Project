/*
 * Project 3: Network Header Flag Decoder (C version)
 * Build: gcc -std=c11 -Wall -Wextra -O0 -g main.c -o project_c
 *
 * Bit layout of the 8-bit status byte:
 *   bit: 7 6 5 | 4        | 3     | 2          | 1         | 0
 *        reserved| PRIORITY | ERROR | RETRANSMIT | ENCRYPTED | LINK_UP
 *
 * Bits are extracted with AND and right shift only (no / or %).
 */
#include <stdio.h>

typedef struct {
    unsigned int link_up;
    unsigned int encrypted;
    unsigned int retransmit;
    unsigned int error;
    unsigned int priority;
    unsigned int reserved;   /* bits 7..5 shifted down: 0..7 */
} Flags;

/* Step 1: flag extraction (masks and shifts only). */
static Flags decode_flags(unsigned int value)
{
    Flags f;
    f.link_up    =  value        & 1u;
    f.encrypted  = (value >> 1)  & 1u;
    f.retransmit = (value >> 2)  & 1u;
    f.error      = (value >> 3)  & 1u;
    f.priority   = (value >> 4)  & 1u;
    f.reserved   = (value >> 5)  & 7u;
    return f;
}

/* Step 2: alert decision, kept separate for easier testing. */
static int should_alert(const Flags *f)
{
    return (f->error == 1u) || (f->link_up == 0u);
}

/* Extra credit: print the byte as 8 binary digits without a library. */
static void print_binary(unsigned int value)
{
    for (int i = 7; i >= 0; i--)
        putchar('0' + (int)((value >> i) & 1u));
}

int main(void)
{
    long input;

    printf("Enter status byte (0-255): ");
    if (scanf("%ld", &input) != 1) {
        printf("Invalid input: value must be an integer from 0 to 255.\n");
        return 1;
    }

    /* Casting to unsigned makes -1 huge, so one comparison rejects
       both negative numbers and numbers above 255. */
    if ((unsigned long)input > 255UL) {
        printf("Invalid input: value must be an integer from 0 to 255.\n");
        return 1;
    }

    unsigned int value = (unsigned int)input;
    Flags f = decode_flags(value);

    printf("Status byte = %u (binary ", value);
    print_binary(value);
    printf(")\n");
    printf("LINK_UP=%u\n",    f.link_up);
    printf("ENCRYPTED=%u\n",  f.encrypted);
    printf("RETRANSMIT=%u\n", f.retransmit);
    printf("ERROR=%u\n",      f.error);
    printf("PRIORITY=%u\n",   f.priority);
    printf("RESERVED=%u\n",   f.reserved);
    printf("ALERT=%s\n", should_alert(&f) ? "YES" : "NO");
    return 0;
}
