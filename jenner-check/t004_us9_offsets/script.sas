/* Caller for US9_OFFSETS, from "Macros.sas" (ITA-ECSAS/Antidumping).
   US9_OFFSETS is a statement-only macro (no PROC or DATA/RUN of its own)
   that the U.S. margin program %INCLUDEs inside its own transaction-level
   DATA step: it compares CM vs. U.S. commission dollars to compute a
   commission offset (COMOFFSET), then a CEP offset capped by indirect
   selling and inventory carrying costs. Mock per-transaction commission
   and CEP figures below stand in for the case-specific sales database. */

%MACRO US9_OFFSETS;

        /* Commissions are greater in the CM than in the U.S. market. */
        IF COMMDOL GT USCOMM THEN
        DO;
            COMOFFSET = -1 * MIN(USINDCOMM,(COMMDOL-USCOMM));
            RINDSELLH = INDDOL;
        END;

        /* Commissions are greater in the U.S. market than in the CM. */
        ELSE IF USCOMM GT COMMDOL THEN
        DO;
            COMOFFSET = MIN(ICOMMDOL,(USCOMM-COMMDOL));
            RINDSELLH = INDDOL - COMOFFSET;
        END;

        /* Commissions are equal in both markets */
        ELSE
        DO;
            COMOFFSET = 0;
            RINDSELLH = INDDOL;
        END;

        /* CEP Offset */
        IF USECEPOFST = 'YES'
        THEN CEPOFFSET = MIN((CEPICC + CEPISELL), RINDSELLH);
        ELSE CEPOFFSET = 0;

%MEND US9_OFFSETS;

DATA USSALES;
    INPUT SALEID $ COMMDOL USCOMM USINDCOMM ICOMMDOL INDDOL CEPICC CEPISELL USECEPOFST $3.;
    DATALINES;
S001 12.00 8.50 5.00 6.00 40.00 3.00 2.00 YES
S002 6.00 15.00 5.00 7.50 30.00 4.00 3.00 YES
S003 10.00 10.00 5.00 5.00 25.00 2.00 1.00 NO
S004 20.00 4.00 3.00 4.00 50.00 6.00 5.00 YES
;
RUN;

DATA USSALES;
    SET USSALES;
    %US9_OFFSETS
RUN;

PROC PRINT DATA = USSALES;
    VAR SALEID COMMDOL USCOMM COMOFFSET RINDSELLH CEPOFFSET;
    TITLE "COMMISSION AND CEP OFFSETS BY TRANSACTION";
RUN;
