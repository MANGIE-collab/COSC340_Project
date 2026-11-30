# Project 3: Network Header Flag Decoder

Systems Programming Group Project: C and x86-64 assembly implementations of the same program.

## Group Members and Division of Work

| Member | Responsibilities |
|---|---|
| _Name 1_ | _e.g., C implementation (`src/main.c`)_ |
| _Name 2_ | _e.g., Assembly implementation (`src/main.s`)_ |
| _Name 3_ | _e.g., Testing and comparison of C vs. assembly output_ |
| _Name 4_ | _e.g., Report, bit diagram, and demo recording_ |

_Replace the placeholders above with your group's actual names and roles._

## Overview

A network technician receives a simplified 8-bit status byte from a diagnostic device. The program reads one decimal value from 0 to 255, decodes it into individual flags, and reports whether an alert should be issued.

Bit layout of the status byte:

| Bit | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|---|---|---|
| Meaning | Reserved | Reserved | Reserved | PRIORITY | ERROR | RETRANSMIT | ENCRYPTED | LINK_UP |

The program prints:
- The input value in decimal and as eight binary digits (extra credit).
- Each of the five flags as 0 or 1.
- The reserved value (bits 7-5 shifted down, a number from 0 to 7).
- `ALERT=YES` if ERROR=1 **or** LINK_UP=0, otherwise `ALERT=NO`.

Input outside 0-255 (such as 256 or -1) or non-numeric input is rejected with an error message and exit code 1.

## Requirements and Dependencies

- 64-bit Linux
- GCC (with the GNU assembler, `as`)
- No external libraries; only the standard C library (`printf`, `scanf`, `putchar`)

## Project Structure

```
.
├── README.md
└── src/
    ├── main.c    # C implementation
    └── main.s    # x86-64 assembly implementation (AT&T syntax, System V AMD64 ABI)
```

Each version is independently buildable.

## Build Instructions

From the `src/` directory:

```bash
# C version (warnings enabled)
gcc -std=c11 -Wall -Wextra -O0 -g main.c -o project_c

# Assembly version
gcc -no-pie -g main.s -o project_asm
```

## Run Instructions

```bash
./project_c
./project_asm
```

Each program prompts for one integer and reads it from standard input. You can also pipe a value in:

```bash
echo 9 | ./project_c
echo 9 | ./project_asm
```

## Sample Session

```
$ ./project_c
Enter status byte (0-255): 9
Status byte = 9 (binary 00001001)
LINK_UP=1
ENCRYPTED=0
RETRANSMIT=0
ERROR=1
PRIORITY=0
RESERVED=0
ALERT=YES
```

The assembly version prints the same output:

```
$ ./project_asm
Enter status byte (0-255): 9
Status byte = 9 (binary 00001001)
LINK_UP=1
ENCRYPTED=0
RETRANSMIT=0
ERROR=1
PRIORITY=0
RESERVED=0
ALERT=YES
```

Invalid input:

```
$ ./project_c
Enter status byte (0-255): 256
Invalid input: value must be an integer from 0 to 255.
```

## Test Cases

Both programs were run on each input and their outputs compared; they were identical in every case.

| Test | Input | Expected result | Result |
|---|---|---|---|
| All clear | 3 | LINK_UP=1, ENCRYPTED=1, ALERT=NO | Pass |
| Error flag | 9 | LINK_UP=1, ERROR=1, ALERT=YES | Pass |
| Link down | 2 | LINK_UP=0, ALERT=YES | Pass |
| Reserved bits | 255 | All five flags=1, RESERVED=7, ALERT=YES | Pass |
| Invalid (too large) | 256 | Rejected, exit code 1 | Pass |
| Invalid (negative) | -1 | Rejected, exit code 1 | Pass |
| Invalid (non-numeric) | abc | Rejected, exit code 1 | Pass |
| Zero (boundary) | 0 | All flags 0, ALERT=YES (link down) | Pass |
| Priority only | 16 | PRIORITY=1, LINK_UP=0, ALERT=YES | Pass |

## Design Notes

**C version**
- `decode_flags()` extracts each flag with bitwise AND and right shift only (no division or modulo).
- `should_alert()` is a separate function, so flag extraction and the alert decision can be tested independently.
- Input is read as a signed `long` and cast to unsigned for the range check, so one comparison rejects both negative values and values above 255.

**Assembly version**
- Validation uses `cmpq $255` followed by `ja` (unsigned "above"). A negative input such as -1 looks like a very large unsigned number, so it is rejected by the same test.
- Flags are extracted in a loop using `shrq %cl` and `andq $1`. Flag names are looked up from a table with indexed addressing: `(%rax,%r12,8)`.
- The reserved value uses `shrq $5` followed by `andq $7`.
- The alert condition uses `testq $8` (ERROR) and `testq $1` (LINK_UP), each followed by a conditional jump.
- The stack is 16-byte aligned at every call, `%eax` is set to 0 before each `printf`/`scanf` call, and the values that must survive library calls are kept in callee-saved registers (`%rbx`, `%r12`, `%r13`), which are restored before returning.

**Why decimal input is treated as an 8-bit value:** the status byte is exactly 8 bits, so it can only hold values 0 through 255 (2^8 values). The program therefore rejects anything outside that range rather than truncating it.

## Limitations

- Input must be a single decimal integer; hexadecimal or binary input is not accepted.
- Only the first value on the input is read; extra tokens are ignored.
- Output formatting is identical between versions by design. If you change the wording in one file, change the other to match.
