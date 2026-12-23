-- latam.gp_rejected_invoice - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.gp_rejected_invoice (
    id character varying(18) NOT NULL,
    ownerid character varying(18),
    isdeleted boolean,
    name character varying(80),
    createddate timestamp(0) with time zone,
    createdbyid character varying(18),
    lastmodifieddate timestamp(0) with time zone,
    lastmodifiedbyid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    lastactivitydate date,
    lastvieweddate timestamp(0) with time zone,
    lastreferenceddate timestamp(0) with time zone,
    bmcrf_email_body__c text,
    bmcrf_from_address__c character varying(80),
    bmcrf_rejection_reason__c character varying(100),
    CONSTRAINT gp_rejected_invoice_pkey PRIMARY KEY (id)
);
