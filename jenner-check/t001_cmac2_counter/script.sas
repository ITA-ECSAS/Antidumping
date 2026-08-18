/* Caller for CMAC2_COUNTER, from "Common Macros.sas" (ITA-ECSAS/Antidumping).
   CMAC2_COUNTER is the row-counting utility the repo's programs call after
   each data-quality filter (e.g. NEGDATA_HM, OUTDATES_HM, NOCOST) so the
   analyst can see how many sales records fell into each exception bucket.
   Mock sales data below stands in for the case-specific COMPANY library. */

%MACRO CMAC2_COUNTER (DATASET =, MVAR=);

    %GLOBAL COUNT_&MVAR.;
    PROC SQL NOPRINT;
          SELECT COUNT(*)
           INTO :COUNT_&MVAR.
           FROM &DATASET.;
       QUIT;

%MEND CMAC2_COUNTER ;

/* mock sales records standing in for a respondent's reported sales file */
DATA USSALES;
    INPUT SALEID $ QTY GUP;
    DATALINES;
S001 100 25.50
S002 -5 10.00
S003 200 30.00
S004 50 -1.00
S005 75 18.25
S006 120 22.00
S007 0 15.00
S008 90 40.00
;
RUN;

/* split into a negative-value exception bucket, same as the repo's
   G6_CHECK_SALES logic (QTY <= 0 or GUP <= 0 goes to NEGDATA) */
DATA NEGDATA_US;
    SET USSALES;
    WHERE QTY LE 0 OR GUP LE 0;
RUN;

%CMAC2_COUNTER (DATASET = NEGDATA_US, MVAR = NEGDATA_US);

%PUT # OF US SALES WITH PRICES AND/OR QTY <=0 (NEGDATA_US) = &COUNT_NEGDATA_US;

PROC PRINT DATA = NEGDATA_US;
    TITLE "SALES EXCLUDED FOR NEGATIVE QTY OR PRICE";
RUN;
