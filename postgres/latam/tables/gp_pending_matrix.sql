-- latam.gp_pending_matrix - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.gp_pending_matrix (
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
    bmcrf_pending_reason__c character varying(255),
    bmcrf_queue_name__c character varying(255),
    CONSTRAINT gp_pending_matrix_pkey PRIMARY KEY (id)
);
