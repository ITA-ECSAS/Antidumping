/* Caller for CM4_CEPTOT, from "Macros.sas" (ITA-ECSAS/Antidumping).
   CM4_CEPTOT is the comparison-market macro the CM program calls to build
   the revenue/COGS/selling-expense/movement-expense totals used later in
   CEP profit calculations: it computes per-sale revenue and cost fields,
   then PROC MEANS SUMs them into a single output row. The repo points its
   output at a permanent COMPANY libname keyed by respondent/segment/stage;
   here COMPANY is aliased to WORK so the macro's own naming convention
   runs unmodified. Mock CM sales data below stands in for the
   case-specific respondent database. */

LIBNAME COMPANY "%SYSFUNC(PATHNAME(WORK))";

%LET RUN_CMCEPTOT = YES;
%LET RESPONDENT = RESP1;
%LET SEGMENT = INVEST;
%LET STAGE = PRELIM;
%LET CMQTY = CMQTY;

DATA CMSALES;
    INPUT SALEID $ CMGUP CMGUPADJ CMDISREB CMQTY AVGCOST CMPACK CMDSELL CMISELL CMCOMM CMMOVE;
    DATALINES;
S001 30.00 1.00 0.50 100 18.00 1.50 2.00 1.00 0.75 0.60
S002 25.50 0.80 0.30 85 15.00 1.20 1.80 0.90 0.65 0.50
S003 40.00 2.00 1.00 60 22.00 2.00 3.00 1.50 1.00 0.80
S004 18.75 0.50 0.25 140 12.00 1.00 1.50 0.75 0.55 0.40
;
RUN;

%MACRO CM4_CEPTOT;
    %IF %UPCASE(&RUN_CMCEPTOT) = YES %THEN
    %DO;
        DATA CMSALES;
            SET CMSALES;
                REVENUH  = (CMGUP + CMGUPADJ - CMDISREB) * &CMQTY;
                COGSH    = (AVGCOST + CMPACK) * &CMQTY;
                SELLEXPH = (CMDSELL + CMISELL + CMCOMM) * &CMQTY;
                MOVEEXPH = CMMOVE*&CMQTY;
        RUN;

        PROC MEANS NOPRINT DATA = CMSALES;
            VAR REVENUH COGSH SELLEXPH MOVEEXPH;
            OUTPUT OUT = COMPANY.&RESPONDENT._&SEGMENT._&STAGE._CMCEP (DROP = _FREQ_ _TYPE_)
                   SUM = TOTREVH TOTCOGSH TOTSELLH TOTMOVEH;
        RUN;

        PROC PRINT DATA = COMPANY.&RESPONDENT._&SEGMENT._&STAGE._CMCEP;
            TITLE3 "CM VALUES FOR CEP PROFIT CALCULATIONS";
        RUN;
    %END;
%MEND CM4_CEPTOT;

%CM4_CEPTOT
