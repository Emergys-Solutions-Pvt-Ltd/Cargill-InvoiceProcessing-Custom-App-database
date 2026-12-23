-- latam.sf_report - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sf_report (
    id text NOT NULL,
    ownerid text,
    foldername text,
    createddate text,
    createdbyid text,
    lastmodifieddate text,
    lastmodifiedbyid text,
    isdeleted text,
    name text,
    description text,
    developername text,
    namespaceprefix text,
    lastrundate text,
    systemmodstamp text,
    format text,
    lastvieweddate text,
    lastreferenceddate text,
    reporttypeapiname text,
    CONSTRAINT sf_report_pkey PRIMARY KEY (id)
);
