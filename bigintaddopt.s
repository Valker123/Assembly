/*--------------------------------------------------------------------*/
/* bigintaddopt.s                                                     */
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

// stack offsets for saved callee-saved registers
.equ SAVED_X19, 8
.equ SAVED_X20, 16
.equ SAVED_X21, 24

// register names
lLarger .req x19
lLength1 .req x20
lLength2 .req x21

/* Return the larger of lLength1 and lLength2 */

BigInt_larger:
// Prolog. Allocate the stack frame and save the return address as well
// as the caller's original values of x19 through x21
    sub sp, sp, LARGER_STACK_BYTECOUNT
    str x30, [sp]
    str lLarger, [sp, SAVED_X19] //Save x19, use for lLarger
    str lLength1, [sp, SAVED_X20] //Save x20, use for lLength1
    str lLength2, [sp, SAVED_X21] //Save x21, use for lLength2
    mov lLength1, x0 //save lLength1 in the lLength1 register
    mov lLength2, x1 //save lLength2 in the lLength2 register

    // if (lLength1 <= lLength2) goto ELSE;
    cmp lLength1, lLength2
    ble ELSE
    
    // lLarger = lLength1;
    mov lLarger, lLength1
    b END
    
ELSE: 
    //lLarger = lLength2;
    mov lLarger, lLength2

END:
// Return lLarger in x0 and restore the return address and the stack
    mov x0, lLarger //prepare to return lLarger
    ldr x30, [sp] //restore x30
    ldr lLarger, [sp, SAVED_X19] //Restore x19
    ldr lLength1, [sp, SAVED_X20] //Restore x20
    ldr lLength2, [sp, SAVED_X21] //Restore x21
    add sp, sp, LARGER_STACK_BYTECOUNT
    ret
    
.size BigInt_larger, (. - BigInt_larger)

/*--------------------------------------------------------------------*/

//enumerated constants
.equ TRUE, 1
.equ FALSE, 0

//structured field offsets
.equ lLength, 0
.equ aulDigits, 8

.equ BIGINTADD_STACK_BYTECOUNT, 64

// stack offsets for the callee saved registers
.equ SAVED_X19, 8
.equ SAVED_X20, 16
.equ SAVED_X21, 24
.equ SAVED_X22, 32
.equ SAVED_X23, 40
.equ SAVED_X24, 48
.equ SAVED_X25, 56

// max digits
.equ MAX_DIGITS, 32768

//size of unsigned long
.equ SIZEOF_ULONG, 8

//register names
ulCarry .req x19
ulSum .req x20
lIndex .req x21
lSumLength .req x22
oAddend1 .req x23
oAddend2 .req x24
oSum .req x25

.global BigInt_add

/* Add the integers pointed to by oAddend1 and oAddend2. Store the
result in the BigInt pointed to by oSum. All three pointers must not
be NULL, and oSum must be different from both of the input objects.
Return TRUE (1) if the result fits within the maximum amount of digits
and FALSE (0) otherwise. */

BigInt_add:
// Prolog. Allocate the stack frame and save the return address as well
// as the original caller's values of x19 through x25.
    sub sp, sp, BIGINTADD_STACK_BYTECOUNT
    str x30, [sp]
    str ulCarry, [sp, SAVED_X19] //Save x19, use for ulCarry
    str ulSum, [sp, SAVED_X20] //Save x20, use for ulSum
    str lIndex, [sp, SAVED_X21] //Save x21, use for lIndex
    str lSumLength, [sp, SAVED_X22] //Save x22, use for lSumLength
    str oAddend1, [sp, SAVED_X23] //Save x23, use for oAddend1
    str oAddend2, [sp, SAVED_X24] //Save x24, use for oAddend2
    str oSum, [sp, SAVED_X25] //Save x25, use for oSum

//copy the parameters into callee-saved registers
    mov oAddend1, x0 //save oAddend1 in the oAddend1 register
    mov oAddend2, x1 //save oAddend2 in the oAddend2 register
    mov oSum, x2 // save oSum in the oSum register

// lSumLength = BigInt_larger(oAddend1->lLength, oAddend2->lLength);
// Process as many slots as the longer of oAddend1 and oAddend2 uses
    mov x0, oAddend1
    ldr x0, [x0, lLength]
    mov x1, oAddend2
    ldr x1, [x1, lLength]
    bl BigInt_larger

    mov lSumLength, x0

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
    mov x3, SIZEOF_ULONG
    mov x4, MAX_DIGITS
    mul x2, x3, x4
    bl memset

INITIALIZE:
//ulCarry = 0;
//lIndex = 0;
    mov ulCarry, xzr
    mov lIndex, xzr

ADDITIONLOOP:
// if (lIndex >= lSumLength) goto LOOPEND;
    cmp lIndex, lSumLength
    bge LOOPEND

// Begin this array position with the carry from the previous one
// ulSum = ulCarry;
    mov ulSum, ulCarry

// Reset the outgoing carry for this array position
// ulCarry = 0;
    mov ulCarry, xzr

// ulSum += oAddend1->aulDigits[lIndex];
    add x1, oAddend1, aulDigits
    ldr x1, [x1, lIndex, lsl 3]
    add ulSum, ulSum, x1

// Detect unsigned wraparound when adding the incoming carry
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

// Detect unsigned wraparound when adding the second operand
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
    b ADDITIONLOOP

LOOPEND:
// A final carry requires one additional array element
// if (ulCarry != 1) goto SETLENGTH;
    cmp ulCarry, #1
    bne SETLENGTH

//if (lSumLength != MAX_DIGITS) goto CARRYOUT;
    cmp lSumLength, MAX_DIGITS
    bne CARRYOUT

// Epilog. Return False, restore the caller's registers, and release the
// stack frame
    mov x0, FALSE
    ldr x30, [sp]
    ldr ulCarry, [sp, SAVED_X19] //restore x19
    ldr ulSum, [sp, SAVED_X20] //restore x20
    ldr lIndex, [sp, SAVED_X21] //restore x21
    ldr lSumLength, [sp, SAVED_X22] //restore x22
    ldr oAddend1, [sp, SAVED_X23] //restore x23
    ldr oAddend2, [sp, SAVED_X24] //restore x24
    ldr oSum, [sp, SAVED_X25] //restore x25
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

CARRYOUT:
// Append the final carry as the new highest used digit
// oSum->aulDigits[lSumLength] = 1
    add x1, oSum, aulDigits
    mov x2, #1
    str x2, [x1, lSumLength, lsl 3]

//lSumLength++;
    add lSumLength, lSumLength, #1

SETLENGTH:
// Record how many array elements the result uses
//oSum->lLength = lSumLength;
    str lSumLength, [oSum, lLength]

// Epilog. Return True, restore the caller's registers, and release the
// stack frame
    mov x0, TRUE
    ldr x30, [sp]
    ldr ulCarry, [sp, SAVED_X19] //restore x19
    ldr ulSum, [sp, SAVED_X20] //restore x20
    ldr lIndex, [sp, SAVED_X21] //restore x21
    ldr lSumLength, [sp, SAVED_X22] //restore x22
    ldr oAddend1, [sp, SAVED_X23] //restor x23
    ldr oAddend2, [sp, SAVED_X24] //restore x24
    ldr oSum, [sp, SAVED_X25] //restore x25
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

.size BigInt_add, (. - BigInt_add)
