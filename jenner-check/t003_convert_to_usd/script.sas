/* Caller for CONVERT_TO_USD, from "Macros.sas" (ITA-ECSAS/Antidumping).
   CONVERT_TO_USD is the array-based currency-conversion utility the U.S.
   sales margin program calls (as US3_USD_CONVERSION) to turn foreign-
   currency adjustment fields into U.S. dollars using a daily exchange
   rate, then drops the original non-converted variables. Mock sales data
   below stands in for the case-specific respondent database; EXRATE_1 is
   a fabricated daily exchange rate merged onto each sale. */

%LET PRINTOBS = 25;
%LET USDATE = SALEDATE;

DATA USSALES;
    INPUT SALEID $ SALEDATE :date9. COAL_SV FREIGHT_SV EXRATE_1;
    FORMAT SALEDATE date9.;
    DATALINES;
S001 15JAN2024 120.00 15.50 0.7350
S002 03FEB2024 95.25 12.00 0.7402
S003 22MAR2024 210.00 30.75 0.7288
S004 10APR2024 60.00 8.25 0.7415
S005 05MAY2024 175.50 20.00 0.7360
;
RUN;

%MACRO CONVERT_TO_USD (USE_EXRATES = , EXDATA = , VARS_TO_USD =);
    %IF %UPCASE(&USE_EXRATES) = YES %THEN
    %DO;
        DATA USSALES;
            SET USSALES;

            /*************************************************/
            /** THE FOLLOWING ARRAY USES THE MACRO VARIABLE **/
            /** VAR_TO_USD TO CONVERT ADJUSTMENTS EXPRESSED **/
            /** IN FOREIGN CURRENCY TO U.S. DOLLARS.        **/
            /*************************************************/

            ARRAY CONVERT (*) &VARS_TO_USD;

            %LET I = 1;

            /****************************************************/
            /** CREATE A LIST OF REVISED VARIABLES NAMES WITH  **/
            /** THE SUFFIX _USD. LOOP THROUGH THE VARIABLES IN **/
            /** THE ORIGINAL LIST AND ADD THE REVISED VARIABLE **/
            /** NAMES TO THE MACRO VARIABLE VARS_IN_USD.       **/
            /****************************************************/

            %LET VARS_IN_USD = ;
            %DO %UNTIL (%SCAN(&VARS_TO_USD, &I, %STR( )) = %STR());
                %LET VARS_IN_USD = &VARS_IN_USD
                %SYSFUNC(COMPRESS(%SCAN(&VARS_TO_USD, &I, %STR( )) _USD));
                %LET I = %EVAL(&I + 1);
            %END;
            %LET VARS_IN_USD = %CMPRES(&VARS_IN_USD);

            ARRAY CONVERTED (*) &VARS_IN_USD;

            /*********************************************************/
            /** CONVERT THE ORIGINAL VARIABLES IN THE ARRAY CONVERT **/
            /** TO U.S DOLLARS USING THE DAILY EXCHANGE RATE AND    **/
            /** ASSIGN THE NEW VALUES TO NEW VARIABLES WITH THE     **/
            /** ORIGINAL NAME AND THE SUFFIX _USD THAT ARE IN THE   **/
            /** ARRAY CONVERTED.                                    **/
            /**                                                     **/
            /** FOR EXAMPLE, IF THE VARIABLE COAL_SV IS DENOMINATED **/
            /** IN A FOREIGN CURRENCY, THE VARIABLE COAL_SV_USD IS  **/
            /** CREATED AND DENOMINATED IN U.S. DOLLARS.            **/
            /*********************************************************/

            DO I = 1 TO DIM(CONVERT);
                CONVERTED(I) = CONVERT(I) * EXRATE_&EXDATA;
            END;
        RUN;

        PROC PRINT DATA = USSALES (OBS=&PRINTOBS);
            VAR &USDATE EXRATE_&EXDATA &VARS_TO_USD &VARS_IN_USD;
            TITLE3 "SAMPLE OF FOREIGN CURRENCY VARIABLES CONVERTED INTO U.S. DOLLARS USING EXRATE_&EXDATA";
        RUN;

        /************************************************/
        /** DROP THE ORIGINAL NON-CONVERTED VARIABLES. **/
        /************************************************/

        DATA USSALES;
            SET USSALES (DROP = &VARS_TO_USD);
        RUN;
    %END;
%MEND CONVERT_TO_USD;

OPTIONS NOSYMBOLGEN;
%CONVERT_TO_USD (USE_EXRATES = YES, EXDATA = 1, VARS_TO_USD = COAL_SV FREIGHT_SV);
OPTIONS SYMBOLGEN;
