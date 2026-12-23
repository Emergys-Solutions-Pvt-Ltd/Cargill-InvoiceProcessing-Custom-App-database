-- latam.gp_po_number - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.gp_po_number (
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
    bmcrf_concatenate_ponumber_branchplant__c character varying(1300),
    bmcrf_linkedinvoice_branchplant__c character varying(1300),
    bmcrf_linkedinvoice_name__c character varying(1300),
    bmcrf_linkedinvoice__c character varying(18),
    bmcrf_po_count__c numeric(1,0),
    bmcrf_po_number__c character varying(30),
    bmcrf_po_status__c character varying(255),
    bmcrf_createdby_name__c character varying(1300),
    bmcrf_last_modifiedby_name__c character varying(1300),
    CONSTRAINT gp_po_number_pkey PRIMARY KEY (id)
);
