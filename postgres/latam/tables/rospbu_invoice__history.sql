-- latam.rospbu_invoice__history - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.rospbu_invoice__history (
    id text NOT NULL,
    isdeleted text,
    parentid text,
    createdbyid text,
    createddate text,
    field text,
    datatype text,
    oldvalue text,
    newvalue text,
    CONSTRAINT rospbu_invoice__history_pkey PRIMARY KEY (id)
);
