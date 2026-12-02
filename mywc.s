/*--------------------------------------------------------------------*/
/* mywc.s                                                             */
/* Author: Vincent Liu & Rashmiya Hasan                               */
/*--------------------------------------------------------------------*/

.section .rodata

printCount:
    .string "%7ld %7ld %7ld\n"

/*--------------------------------------------------------------------*/
.section .data

lLineCount:
        .quad   0
lWordCount:
        .quad   0
lCharCount:
        .quad   0

iInWord:
        .word   0

/*--------------------------------------------------------------------*/
.section .bss

iChar:
        .skip   4
/*--------------------------------------------------------------------*/
.section .text

//enumerated constants
.equ TRUE, 1
.equ FALSE, 0
.equ EOF, -1

.equ COUNT_STACK_BYTECOUNT, 16

.global main
/*--------------------------------------------------------------------*/


/* Write to stdout counts of how many lines, words, and characters
   are in stdin. A word is a sequence of non-whitespace characters.
   Whitespace is defined by the isspace() function. Return 0. */

main: 
    //prolog. Reserve stack space and save the caller's return address
    sub sp, sp, COUNT_STACK_BYTECOUNT
    str x30, [sp]
    
COUNTLOOP:
    // iChar = getchar() 
    bl  getchar // return the character or EOF in w0
    adr x1, iChar // x1 gets the address of iChar
    str w0, [x1] // stores the value of w0 into iChar
    
    // if (iChar == EOF) goto LASTIF;
    cmp w0, EOF //compare the returned int with EOF (-1)
    beq LASTIF // if equal go to LASTIF

    // lCharCount++
    adr x1, lCharCount //address of lCharCount in x1
    ldr x2, [x1] // loads lCharCount into x2
    add x2, x2, #1 // adds 1 to x2
    str x2, [x1] //stores x2 back into lCharCount

    // if (!isspace(iChar)) goto ELSE;
    adr x1, iChar
    ldr w0, [x1] // reload iChar into w0
    bl isspace
    cmp w0, #0
    beq ELSE

    // if (!iInWord) goto LASTLOOPIF
    adr x1, iInWord // puts address of iInWord in x1
    ldr w2, [x1] // puts value of iInWord into w2
    cmp w2, #0 //compares value of iInWord with FALSE (0)
    beq LASTLOOPIF

    // lWordCount++
    adr x1, lWordCount // address of lWordCount in x1
    ldr x2, [x1] // loads the contents of lWordCount into x2
    add x2, x2, #1 // adds 1 to x2
    str x2, [x1]

    // iInWord = FALSE
    adr x1, iInWord // address of iInWord
    mov w2, #0 // w2 gets the value 0
    str w2, [x1] // stores the contents of w2 into iInWord
    b   LASTLOOPIF

ELSE:
    //if (iInWord) goto LASTLOOPIF
    adr x1, iInWord // puts address of iInWord in x1
    ldr w2, [x1] // puts value of iInWord into w2
    cmp w2, #1 //compares value of iInWord with TRUE (1)
    beq LASTLOOPIF

    // iInWord = TRUE
    mov w2, TRUE //stores TRUE (1) into w2
    str w2, [x1] //stores the contents of w2 into iInWord

LASTLOOPIF:
    // if (iChar != '\n') goto COUNTLOOP;
    adr x1, iChar // puts address of iChar in x1
    ldr w0, [x1] // puts value of iChar into w0
    cmp w0, #'\n' //compares value of iChar with \n
    bne COUNTLOOP

    // lLineCount++;
    adr x1, lLineCount // address of lLineCount in x1
    ldr x2, [x1] // loads lLineCount into x2
    add x2, x2, #1 // adds 1 to x2
    str x2, [x1]
    b COUNTLOOP

LASTIF:
    // if (!iInWord) goto END
    adr x1, iInWord // puts address of iInWord in x1
    ldr w2, [x1] // puts value of iInWord into w2
    cmp w2, FALSE //compares value of iInWord with FALSE (0)
    beq END

    // lWordCount++
    adr x1, lWordCount // address of lWordCount in x1
    ldr x2, [x1] // loads the contents of lWordCount into x2
    add x2, x2, #1 // adds 1 to x2
    str x2, [x1]

END:
    // printf("%7ld %7ld %7ld\n", lLineCount, lWordCount, lCharCount);
    adr x0, printCount
    adr x1, lLineCount
    ldr x1, [x1]
    adr x2, lWordCount
    ldr x2, [x2]
    adr x3, lCharCount
    ldr x3, [x3]
    bl printf

    // Epilog and return 0
    mov w0, 0
    ldr x30, [sp]
    add sp, sp, COUNT_STACK_BYTECOUNT
    ret

    .size   main, (. - main)
    