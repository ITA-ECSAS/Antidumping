/* Caller for US2_SALETYPE, from "Macros.sas" (ITA-ECSAS/Antidumping).
   US2_SALETYPE sets the SALE_TYPE indicator the margin program compares
   against later. When the reported SALETYPE variable is neither the
   literal 'CEP' nor 'EP' (i.e. the raw data carries its own sale-type
   text, as respondents sometimes report), the macro searches it for the
   substring "CEP" using INDEX and PROC MEANS MAX to decide, case-wide,
   whether any CEP sales are present. Mock sales data below stands in for
   the case-specific respondent database. */

%LET SALETYPE = REPORTED_TYPE;

DATA USSALES;
    LENGTH REPORTED_TYPE $20;
    INPUT SALEID $ REPORTED_TYPE $20.;
    DATALINES;
S001 CEP-RESALE
S002 EXPORT PRICE
S003 EXPORT PRICE
S004 CEP-RESALE
;
RUN;

%MACRO US2_SALETYPE;
    FORMAT SALE_TYPE $3.;
    %GLOBAL CEP_PRESENT;

    %IF %UPCASE(&SALETYPE) = CEP %THEN
    %DO;
        SALE_TYPE = 'CEP';
        %LET CEP_PRESENT = YES;
    %END;
    %ELSE %IF %UPCASE(&SALETYPE) = EP %THEN
    %DO;
        SALE_TYPE = 'EP';
        %LET CEP_PRESENT = NO;
        %GLOBAL CEPROFIT;
        %LET CEPROFIT = NA;
    %END;
    %ELSE
    %DO;
        SALE_TYPE = LEFT(COMPRESS(&SALETYPE));
        CEP_FIND = INDEX((UPCASE(SALE_TYPE)),"CEP");
        RUN;

        PROC MEANS NOPRINT DATA = USSALES;
            VAR CEP_FIND;
            OUTPUT OUT = CEPFIND (DROP=_FREQ_ _TYPE_) MAX=CEPFIND;
        RUN;

        DATA _NULL_;
            SET CEPFIND;
            IF CEPFIND GT 0 THEN CEP_PRESENT = "YES";
            ELSE CEP_PRESENT = "NO";
            CALL SYMPUT("CEP_PRESENT",CEP_PRESENT);
        RUN;

        DATA USSALES;
        SET USSALES;

    %END;

%MEND US2_SALETYPE;

DATA USSALES;
    SET USSALES;
    %US2_SALETYPE
RUN;

%PUT NOTE: CEP_PRESENT = &CEP_PRESENT;

PROC PRINT DATA = USSALES;
    VAR SALEID REPORTED_TYPE SALE_TYPE CEP_FIND;
    TITLE "SALE TYPE CLASSIFICATION";
RUN;
