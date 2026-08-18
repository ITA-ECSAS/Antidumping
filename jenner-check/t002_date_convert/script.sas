/* Caller for DATE_CONVERT, from "Macros.sas" (ITA-ECSAS/Antidumping).
   DATE_CONVERT is the macro the ME margin programs call on the sale-date
   variable of the sales database: it probes the variable's current format
   with VFORMATN, and if it isn't already a SAS date format, converts it
   with the ANYDTDTE informat and prints a before/after comparison. Mock
   sales data below stands in for the case-specific respondent database. */

%LET PRINTOBS = 25;
%LET SALESDB = USSALES;

/* sale dates reported as plain text (MM/DD/YYYY), the common case this
   macro exists to fix -- a respondent's raw sales extract rarely arrives
   in SAS date format */
DATA USSALES;
    INPUT SALEID $ SALEDATE :$10. QTY;
    DATALINES;
S001 01/15/2024 100
S002 02/03/2024 85
S003 03/22/2024 60
S004 04/10/2024 140
S005 05/05/2024 95
;
RUN;

%MACRO DATE_CONVERT(DATE, TYPE);
    %GLOBAL SALEDATE_FORMAT DATE_FORMAT&TYPE;
    DATA _NULL_;
        SET &SALESDB;
        IF _N_=1 THEN
        DO;
            LENGTH SALEDATEFORM $4;
            SALEDATEFORM = VFORMATN(&DATE);
            IF SUBSTR(SALEDATEFORM,1,1) = '$' THEN
                SALEDATE_FORMAT_TYPE = 'CHARACTER';
            ELSE
            IF SALEDATEFORM IN( 'DATE','WEEK','YYMM', 'MMDD','WORD') THEN
                SALEDATE_FORMAT_TYPE = 'DATE';
            ELSE
                SALEDATE_FORMAT_TYPE = 'NUMERIC';

            CALL SYMPUT ('SALEDATE_FORMAT',SALEDATE_FORMAT_TYPE);
        END;
    RUN;

    %IF &SALEDATE_FORMAT = DATE %THEN
    %DO;
        %LET DATE_FORMAT&TYPE = YES;
    %END;

    /*********************************************/
    /* Attempt to convert the sale date variable */
    /* to date format, when necessary.           */
    /*********************************************/

    %IF &SALEDATE_FORMAT NE DATE %THEN
    %DO;
        DATA &SALESDB;
            SET &SALESDB (RENAME = (&DATE = DATE_TEMP));
            FORMAT &DATE DATE9.;
            &DATE = INPUT(DATE_TEMP, ANYDTDTE21.);
        RUN;

        /************************************************/
        /* Retest the format of converted date variable */
        /* to see if conversion was successful.         */
        /************************************************/

        DATA _NULL_;
            LENGTH CONVERTDATEFORM $4;
            SET &SALESDB;
            IF _N_ = 1;
            CONVERTDATEFORM = VFORMATN(&DATE);
            IF CONVERTDATEFORM IN('DATE','WEEK','YYMM', 'MMDD','WORD') THEN
                CONVERTDATE = 'YES';
            ELSE
                CONVERTDATE = 'NO';
            CALL SYMPUT('CONVERT_SUCCESS', CONVERTDATE);
         RUN;

         %IF &CONVERT_SUCCESS = YES %THEN
         %DO;
             %LET DATE_FORMAT&TYPE = YES;

             PROC PRINT DATA = &SALESDB (OBS = &PRINTOBS) SPLIT="*";
                 VAR DATE_TEMP &DATE;
                 LABEL DATE_TEMP = "ORIGINAL*DATE*VARIABLE*==========="
                       &DATE = "CONVERTED*DATE*VARIABLE*===========";
                 TITLE3 "CHECK OF SALE DATE VARIABLE CONVERSION, FIRST &PRINTOBS OBSERVATIONS";
                 TITLE5 "If converted data is missing or not correct, further action will be required.";
                 TITLE6 "If original data is missing and the converted date is 01JAN1960, then variable &date is uninitialized.";
             RUN;
         %END;
         %ELSE
         %IF &CONVERT_SUCCESS = NO %THEN
         %DO;
             %LET DATE_FORMAT&TYPE = NO;

             PROC PRINT DATA = &SALEDB (OBS = &PRINTOBS) SPLIT="*";
                 VAR DATE_TEMP &DATE;
                 LABEL DATE_TEMP = "ORIGINAL*DATE*VARIABLE*==========="
                       &DATE = "CONVERTED*DATE*VARIABLE*===========";
                 TITLE3 "THE AUTOMATIC ATTEMPT TO CONVERT &DATE, A &SALEDATE_FORMAT VARIABLE, WAS NOT SUCCESSFUL.";
                 TITLE5 "Note:  Before exchange rates can be merged or month designations assigned in administrative,";
                 TITLE6 "reviews, the variable will have to be converted to SAS date format by an alternative method.";
             RUN;
        %END;
    %END;
%MEND DATE_CONVERT;

%DATE_CONVERT(SALEDATE, US);
