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

//enumerated constants
.equ TRUE, 1
.equ FALSE, 0

//structured filed offsets
.equ lLength, 0
.equ aulDigits, 8

.equ BIGINTADD_STACK_BYTECOUNT, 64

// local variable stack offsets
.equ SAVED_X19, 8
.equ SAVED_X20, 16
.equ SAVED_X21, 24
.equ SAVED_X22, 32
.equ SAVED_X23, 40

// parameter variable stack offsets
.equ SAVED_X23, 40
.equ SAVED_X24, 48
.equ SAVED_X25, 56

// max digits
.equ MAX_DIGITS, 32768

//register names
ulCarry .req x19
ulSum .req x20
lIndex .req x21
lSumLength .req x22
oAddend1 .req x23
oAddend2 .req x24
oSum .req x25

.global BigInt_add

/*--------------------------------------------------------------------*/
/* BigInt_add
/* Assign the sum of oAddend1 and oAddend2 to oSum. 
/* Parameter: oAddend1 
/*--------------------------------------------------------------------*/

BigInt_add:
 // Prolog
    sub sp, sp, BIGINTADD_STACK_BYTECOUNT
    str x30, [sp]
    str ulCarry, [sp, SAVED_X19] //Save x19, use for ulCarry
    str ulSum, [sp, SAVED_X20] //Save x20, use for ulSum
    str lIndex, [sp, SAVED_X21] //Save x21, use for lIndex
    str lSumLength, [sp, SAVED_X22] //Save x21, use for lSumLength
    str oAddend1, [sp, SAVED_X23] //Save x20, use for oAddend1
    str oAddend2, [sp, SAVED_X24] //Save x21, use for oAddend2
    str oSum, [sp, SAVED_X25] //Save x21, use for oSum
    
    mov oAddend1, x0 //save oAddend1 in the oAddend1 register
    mov oAddend2, x1 //save oAddend2 in the oAddend2 register
    mov oSum, x2 // save oSum in the oSum register

// lSumLength = BigInt_larger(oAddend1->lLength, oAddend2->lLength);
    mov x0, oAddend1
    ldr x0, [x0, lLength]
    mov x1, oAddend2
    ldr x1, [x1, lLength]

//Inlined BigInt_larger
// if (lLength1 <= lLength2) goto ELSE;
    cmp x0, x1
    ble ELSE
    mov lSumLength, x0
    b END
ELSE:
    mov lSumLength, x1
END:
// if (oSum->lLength <= lSumLength) goto INITIALIZE;
    mov x0, oSum
    ldr x0, [x0, lLength]
    mov x1, lSumLength
    cmp x0, x1
    ble INITIALIZE

//memset(oSum->aulDigits, 0, MAX_DIGITS * sizeof(unsigned long));
    mov x0, oSum
    add x0, x0, aulDigits
    mov x1, #0
    mov x3, #8
    mov x4, MAX_DIGITS
    mul x2, x3, x4
    bl memset

INITIALIZE:
//ulCarry = 0;
//lIndex = 0;
    mov ulCarry, xzr
    mov lIndex, xzr

//initial check for guarded loop
// if (lIndex >= lSumLength) goto LOOPEND;
    cmp lIndex, lSumLength
    bge LOOPEND
ADDITIONLOOP:
// ulSum = ulCarry;
    mov ulSum, ulCarry

// ulCarry = 0;
    mov ulCarry, xzr

// ulSum += oAddend1->aulDigits[lIndex];
    add x1, oAddend1, aulDigits
    ldr x1, [x1, lIndex, lsl 3]
    add ulSum, ulSum, x1

// if (ulSum >= oAddend1->aulDigits[lIndex]) goto SECONDBIGINT;
    cmp ulSum, x1
    bhs SECONDBIGINT

// ulCarry = 1;
    mov ulCarry, #1

SECONDBIGINT:
// ulSum += oAddend2->aulDigits[lIndex];
    add x1, oAddend2, aulDigits
    ldr x1, [x1, lIndex, lsl 3]
    add ulSum, ulSum, x1

// if (ulSum >= oAddend2->aulDigits[lIndex]) goto SUM;
    cmp ulSum, x1
    bhs SUM

// ulCarry = 1;
    mov ulCarry, #1

SUM:
// oSum->aulDigits[lIndex] = ulSum;
    add x1, oSum, aulDigits
    str ulSum, [x1, lIndex, lsl 3]

//lIndex++; goto ADDITIONLOOP;
    add lIndex, lIndex, #1
    cmp lIndex, lSumLength
    blt ADDITIONLOOP

LOOPEND:
// if (ulCarry != 1) goto SETLENGTH;
    cmp ulCarry, #1
    bne SETLENGTH

//if (lSumLength != MAX_DIGITS) goto CARRYOUT;
    cmp lSumLength, MAX_DIGITS
    bne CARRYOUT

//return epilog FALSE;
    mov x0, FALSE
    ldr x30, [sp]
    ldr ulCarry, [sp, SAVED_X19] //restore x19, use for ulCarry
    ldr ulSum, [sp, SAVED_X20] //restore x20, use for ulSum
    ldr lIndex, [sp, SAVED_X21] //restore x21, use for lIndex
    ldr lSumLength, [sp, SAVED_X22] //restore x22, use for lSumLength
    ldr oAddend1, [sp, SAVED_X23] //restore x23, use for oAddend1
    ldr oAddend2, [sp, SAVED_X24] //restore x24, use for oAddend2
    ldr oSum, [sp, SAVED_X25] //restore x25, use for oSum
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

CARRYOUT:
    // oSum->aulDigits[lSumLength] = 1
    add x1, oSum, aulDigits
    mov x2, #1
    str x2, [x1, lSumLength, lsl 3]

    //lSumLength++;
    add lSumLength, lSumLength, #1

SETLENGTH:
    //oSum->lLength = lSumLength;
    str lSumLength, [oSum, lLength]

    //epilog
    mov x0, TRUE
    ldr x30, [sp]
    ldr ulCarry, [sp, SAVED_X19] //restore x19, use for ulCarry
    ldr ulSum, [sp, SAVED_X20] //restore x20, use for ulSum
    ldr lIndex, [sp, SAVED_X21] //restore x21, use for lIndex
    ldr lSumLength, [sp, SAVED_X22] //restore x22, use for lSumLength
    ldr oAddend1, [sp, SAVED_X23] //restor x23, use for oAddend1
    ldr oAddend2, [sp, SAVED_X24] //restore x24, use for oAddend2
    ldr oSum, [sp, SAVED_X25] //restore x25, use for oSum
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

.size BigInt_add, (. - BigInt_add)
