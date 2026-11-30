#include "bigint.h"
#include "bigintprivate.h"
#include <string.h>
#include <assert.h>

/* In lieu of a boolean data type. */
enum {FALSE, TRUE};

/*--------------------------------------------------------------------*/

/* Return the larger of lLength1 and lLength2. */

static long BigInt_larger(long lLength1, long lLength2)
{
   long lLarger;
   if (lLength1 <= lLength2) goto ELSE;
   lLarger = lLength1;
   goto END;

ELSE:
      lLarger = lLength2;

END:
      return lLarger;
}

/*--------------------------------------------------------------------*/

/* Assign the sum of oAddend1 and oAddend2 to oSum.  oSum should be
   distinct from oAddend1 and oAddend2.  Return 0 (FALSE) if an
   overflow occurred, and 1 (TRUE) otherwise. */

int BigInt_add(BigInt_T oAddend1, BigInt_T oAddend2, BigInt_T oSum)
{
    unsigned long ulCarry;
    unsigned long ulSum;
    long lIndex;
    long lSumLength;

    lSumLength = BigInt_larger(oAddend1->lLength, oAddend2->lLength);


    if (oSum->lLength <= lSumLength) goto INITIALIZE;
    memset(oSum->aulDigits, 0, MAX_DIGITS * sizeof(unsigned long));

INITIALIZE:
    ulCarry = 0;
    lIndex = 0;

ADDITIONLOOP:
    if (lIndex >= lSumLength) goto LOOPEND;
    ulSum = ulCarry;
    ulCarry = 0;
    ulSum += oAddend1->aulDigits[lIndex];

    if (ulSum >= oAddend1->aulDigits[lIndex]) goto SECONDBIGINT;
    ulCarry = 1;

SECONDBIGINT:
    ulSum += oAddend2->aulDigits[lIndex];
    if (ulSum >= oAddend2->aulDigits[lIndex]) goto SUM;
    ulCarry = 1;

SUM:
    oSum->aulDigits[lIndex] = ulSum;
    lIndex++; goto ADDITIONLOOP;

LOOPEND:
    /* Check for a carry out of the last "column" of the addition. */
    if (ulCarry != 1) goto SETLENGTH;
    if (lSumLength != MAX_DIGITS) goto CARRYOUT;
    return FALSE;

CARRYOUT:
    oSum->aulDigits[lSumLength] = 1;
    lSumLength++;

SETLENGTH:
    oSum->lLength = lSumLength;
    return TRUE;
}