/*--------------------------------------------------------------------*/
/* bigintadd.s                                                        */
/* Author: Vincent Liu & Rashmiya Hasan                               */
/*--------------------------------------------------------------------*/

.section .rodata

/*--------------------------------------------------------------------*/
.section .data

/*--------------------------------------------------------------------*/
.section .bss

/*--------------------------------------------------------------------*/
.section .text

.equ LARGER_STACK_BYTECOUNT, 32

// local variable stack offsets
.equ lLarger, 8

// Parameter stack offsets 
.equ lLength1, 16
.equ lLength2, 24

/* Return the larger of lLength1 and lLength2 */

BigInt_larger:
// Prolog. Allocate the stack frame. Save return address and parameters.
    sub sp, sp, LARGER_STACK_BYTECOUNT
    str x30, [sp]
    str x0, [sp, lLength1]
    str x1, [sp, lLength2]

    //long lLength1
    //long lLength2

    // if (lLength1 <= lLength2) goto ELSE;
    ldr x0, [sp, lLength1]
    ldr x1, [sp, lLength2]
    cmp x0, x1
    ble ELSE
    
    // lLarger = lLength1;
    ldr x0, [sp, lLength1]
    str x0, [sp, lLarger]
    b END
    
ELSE: 
    //lLarger = lLength2;
    ldr x1, [sp, lLength2]
    str x1, [sp, lLarger]

END:
// Return lLarger in x0 and restore the return address and the stack
    ldr x0, [sp, lLarger]
    ldr x30, [sp]
    add sp, sp, LARGER_STACK_BYTECOUNT
    ret

.size BigInt_larger, (. - BigInt_larger)

/*--------------------------------------------------------------------*/

//enumerated constants
.equ TRUE, 1
.equ FALSE, 0

//structured filed offsets
.equ lLength, 0
.equ aulDigits, 8
.equ sizeOf_long, 8

.equ BIGINTADD_STACK_BYTECOUNT, 64

// local variable stack offsets
.equ ulCarry, 8
.equ ulSum, 16
.equ lIndex, 24
.equ lSumLength, 32

// parameter variable stack offsets
.equ oAddend1, 40
.equ oAddend2, 48
.equ oSum, 56

// max digits
.equ MAX_DIGITS, 32768

.global BigInt_add

/*Add the integers pointed to by oAddend1 and oAddend2. Store the
result in the BigInt pointed to by oSum. All three pointers must not
be NULL, and oSum must be different from both of the input objects.
Return TRUE (1) if the result fits within the maximum amount of digits
and FALSE (0) otherwise. */

BigInt_add:
// Prolog. Allocate the stack frame. Save return address and parameters.
    sub sp, sp, BIGINTADD_STACK_BYTECOUNT
    str x30, [sp]
    str x0, [sp, oAddend1]
    str x1, [sp, oAddend2]
    str x2, [sp, oSum]

// lSumLength = BigInt_larger(oAddend1->lLength, oAddend2->lLength);
    ldr x0, [sp, oAddend1]
    ldr x0, [x0, lLength]
    ldr x1, [sp, oAddend2]
    ldr x1, [x1]
// Process as many slots as the longer of oAddend1 and oAddend2 uses
    bl BigInt_larger

    str x0, [sp, lSumLength]

// if (oSum->lLength <= lSumLength) goto INITIALIZE;
    ldr x0, [sp, oSum]
    ldr x0, [x0]
    ldr x1, [sp, lSumLength]
    cmp x0, x1
    ble INITIALIZE

//memset(oSum->aulDigits, 0, MAX_DIGITS * sizeof(unsigned long));
    ldr x0, [sp, oSum]
    add x0, x0, aulDigits
    mov x1, #0
    mov x3, sizeOf_long
    mov x4, MAX_DIGITS
    mul x2, x3, x4
    bl memset

INITIALIZE:
//ulCarry = 0;
//lIndex = 0;
    str xzr, [sp, ulCarry]
    str xzr, [sp, lIndex]

ADDITIONLOOP:
// if (lIndex >= lSumLength) goto LOOPEND;
    ldr x0, [sp, lIndex]
    ldr x1, [sp, lSumLength]
    cmp x0, x1
    bge LOOPEND

// Begin this array position with the carry from the previous one
// ulSum = ulCarry;
    ldr x0, [sp, ulCarry]
    str x0, [sp, ulSum]

// Reset the outgoing carry for this array position
// ulCarry = 0;
    str xzr, [sp, ulCarry]

// ulSum += oAddend1->aulDigits[lIndex];
    ldr x0, [sp, lIndex]
    ldr x1, [sp, oAddend1]
    add x1, x1, aulDigits
    ldr x1, [x1, x0, lsl 3]
    ldr x2, [sp, ulSum]
    add x2, x2, x1
    str x2, [sp, ulSum]

// Detect unsigned wraparound when adding the incoming carry
// if (ulSum >= oAddend1->aulDigits[lIndex]) goto SECONDBIGINT;
    ldr x0, [sp, lIndex]
    ldr x1, [sp, oAddend1]
    add x1, x1, aulDigits
    ldr x1, [x1, x0, lsl 3]
    ldr x2, [sp, ulSum]
    cmp x2, x1
    bhs SECONDBIGINT

// ulCarry = 1;
    mov x0, #1
    str x0, [sp, ulCarry]

SECONDBIGINT:
// ulSum += oAddend2->aulDigits[lIndex];
    ldr x0, [sp, lIndex]
    ldr x1, [sp, oAddend2]
    add x1, x1, aulDigits
    ldr x1, [x1, x0, lsl 3]
    ldr x2, [sp, ulSum]
    add x2, x2, x1
    str x2, [sp, ulSum]

// Detect unsigned wraparound when adding the second operand
// if (ulSum >= oAddend2->aulDigits[lIndex]) goto SUM;
    ldr x0, [sp, lIndex]
    ldr x1, [sp, oAddend2]
    add x1, x1, aulDigits
    ldr x1, [x1, x0, lsl 3]
    ldr x2, [sp, ulSum]
    cmp x2, x1
    bhs SUM

// ulCarry = 1;
    mov x0, #1
    str x0, [sp, ulCarry]

SUM:
// oSum->aulDigits[lIndex] = ulSum;
    ldr x0, [sp, lIndex]
    ldr x1, [sp, oSum]
    add x1, x1, aulDigits
    ldr x2, [sp, ulSum]
    str x2, [x1, x0, lsl 3]

//lIndex++; goto ADDITIONLOOP;
    ldr x0, [sp, lIndex]
    add x0, x0, #1
    str x0, [sp, lIndex]
    b ADDITIONLOOP

LOOPEND:
// A final carry requires one additional array element
// if (ulCarry != 1) goto SETLENGTH;
    ldr x0, [sp, ulCarry]
    cmp x0, #1
    bne SETLENGTH

//if (lSumLength != MAX_DIGITS) goto CARRYOUT;
    ldr x0, [sp, lSumLength]
// Report overflow there is no space remaining for the final carry
    cmp x0, MAX_DIGITS
    bne CARRYOUT

// Epilog. Return FALSE and restore the return address and the stack
    mov x0, FALSE
    ldr x30, [sp]
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

CARRYOUT:
// Append the final carry as the new highest used digit
// oSum->aulDigits[lSumLength] = 1
    ldr x0, [sp, lSumLength]
    ldr x1, [sp, oSum]
    add x1, x1, aulDigits
    mov x2, #1
    str x2, [x1, x0, lsl 3]

    //lSumLength++;
    ldr x0, [sp, lSumLength]
    add x0, x0, #1
    str x0, [sp, lSumLength]

SETLENGTH:
// Record how many array elements the result was
//oSum->lLength = lSumLength;
    ldr x0, [sp, oSum]
    ldr x1, [sp, lSumLength]
    str x1, [x0, lLength]

// Epilog. Return TRUE and restore the return address and the stack
    mov x0, TRUE
    ldr x30, [sp]
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

.size BigInt_add, (. - BigInt_add)
