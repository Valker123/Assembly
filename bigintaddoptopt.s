/*--------------------------------------------------------------------*/
/* bigintaddoptopt.s                                                  */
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

//structured field offsets
.equ lLength, 0
.equ aulDigits, 8

.equ BIGINTADD_STACK_BYTECOUNT, 64

// stack offsets for saved callee registers
.equ SAVED_X19, 8
.equ SAVED_X20, 16
.equ SAVED_X21, 24
.equ SAVED_X22, 32
.equ SAVED_X23, 40
.equ SAVED_X24, 48

//size of unsigned long
.equ SIZEOF_ULONG, 8

// max digits
.equ MAX_DIGITS, 32768

//register names
ulSum .req x19
lIndex .req x20
lSumLength .req x21
oAddend1 .req x22
oAddend2 .req x23
oSum .req x24

.global BigInt_add

/* Add the integers pointed to by oAddend1 and oAddend2. Store the
result in the BigInt pointed to by oSum. All three pointers must not
be NULL, and oSum must be different from both of the input objects.
Return TRUE (1) if the result fits within the maximum amount of digits
and FALSE (0) otherwise. */

BigInt_add:
// Prolog. Allocate the stack frame and save the return address as well
// as the original caller's values of x19 through x24.
    sub sp, sp, BIGINTADD_STACK_BYTECOUNT
    str x30, [sp]
    str ulSum, [sp, SAVED_X19] //Save x19, use for ulSum
    str lIndex, [sp, SAVED_X20] //Save x20, use for lIndex
    str lSumLength, [sp, SAVED_X21] //Save x21, use for lSumLength
    str oAddend1, [sp, SAVED_X22] //Save x22, use for oAddend1
    str oAddend2, [sp, SAVED_X23] //Save x23, use for oAddend2
    str oSum, [sp, SAVED_X24] //Save x24, use for oSum
    
    mov oAddend1, x0 //save oAddend1 in the oAddend1 register
    mov oAddend2, x1 //save oAddend2 in the oAddend2 register
    mov oSum, x2 // save oSum in the oSum register

// lSumLength = BigInt_larger(oAddend1->lLength, oAddend2->lLength);
    mov x0, oAddend1
    ldr x0, [x0, lLength]
    mov x1, oAddend2
    ldr x1, [x1, lLength]

// Inlined BigInt_larger. Determine the larger input length directly,
// which avoids a function call to BigInt_larger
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
    mov x3, SIZEOF_ULONG
    mov x4, MAX_DIGITS
    mul x2, x3, x4
    bl memset

INITIALIZE:
//lIndex = 0;
    mov lIndex, #0

// initialize the number of array position remaining
    mov x3, lSumLength
// Guard. Skip the loop if there are no used array elements.
    cmp lIndex, lSumLength
    bge SETLENGTH
// Set the carry flag to 0
    adds xzr, xzr, xzr

ADDITIONLOOP:

//loading values from the corresponding index of oAddend1 and oAddend2
    add x1, oAddend1, aulDigits
    ldr x1, [x1, lIndex, lsl 3]

    add x2, oAddend2, aulDigits
    ldr x2, [x2, lIndex, lsl 3]
// add both array elements and the incoming carry. Leave the outgoing
// carry in the C flag for the next iteration.
    adcs ulSum, x1, x2

SUM:
// oSum->aulDigits[lIndex] = ulSum;
    add x1, oSum, aulDigits
    str ulSum, [x1, lIndex, lsl 3]

// Advance the index and repeat while there are remaning array positions
// preserves the carry produced by adcs
    add lIndex, lIndex, #1
    sub x3, x3, #1 //one fewer slots remain
    cbnz x3, ADDITIONLOOP //jump to addition loop if slots still remain

LOOPEND:
// if carry bit is not equal to 1, the result doesn't need an extra 
// element
    bcc SETLENGTH

// A final carry causes overflow if the array is already full
    cmp lSumLength, MAX_DIGITS
    bne CARRYOUT

// Epilog. Return False, restore the caller's registers, and release the
// stack frame
    mov x0, FALSE
    ldr x30, [sp]
    ldr ulSum, [sp, SAVED_X19] //restore x19
    ldr lIndex, [sp, SAVED_X20] //restore x20
    ldr lSumLength, [sp, SAVED_X21] //restore x21
    ldr oAddend1, [sp, SAVED_X22] //restore x22
    ldr oAddend2, [sp, SAVED_X23] //restore x23
    ldr oSum, [sp, SAVED_X24] //restore x24
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

// Append the final carry as the new highest digit
CARRYOUT:
    // oSum->aulDigits[lSumLength] = 1
    add x1, oSum, aulDigits
    mov x2, #1
    str x2, [x1, lSumLength, lsl 3]

    //lSumLength++;
    add lSumLength, lSumLength, #1

// Record how many array element the result uses
SETLENGTH:
    //oSum->lLength = lSumLength;
    str lSumLength, [oSum, lLength]

// Epilog. Return True, restore the caller's registers, and release the
// stack frame
    mov x0, TRUE
    ldr x30, [sp]
    ldr ulSum, [sp, SAVED_X19] //restore x19
    ldr lIndex, [sp, SAVED_X20] //restore x20
    ldr lSumLength, [sp, SAVED_X21] //restore x21
    ldr oAddend1, [sp, SAVED_X22] //restore x22
    ldr oAddend2, [sp, SAVED_X23] //restore x23
    ldr oSum, [sp, SAVED_X24] //restore x24
    add sp, sp, BIGINTADD_STACK_BYTECOUNT
    ret

.size BigInt_add, (. - BigInt_add)
