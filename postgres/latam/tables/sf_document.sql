-- latam.sf_document - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sf_document (
    id character varying(18) NOT NULL,
    ownerid text,
    isdeleted boolean,
    name character varying(255),
    createddate timestamp(0) with time zone,
    createdbyid character varying(18),
    lastmodifieddate timestamp(0) with time zone,
    lastmodifiedbyid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    lastactivitydate text,
    lastvieweddate timestamp(0) with time zone,
    lastreferenceddate timestamp(0) with time zone,
    bmcservicedesk__author__c text,
    bmcservicedesk__documentdate__c text,
    bmcservicedesk__documentsize__c text,
    bmcservicedesk__documentstatus__c text,
    bmcservicedesk__documenttype__c text,
    bmcservicedesk__enddate__c text,
    bmcservicedesk__filename__c text,
    bmcservicedesk__instanceid__c text,
    bmcservicedesk__keywords__c text,
    bmcservicedesk__locale__c text,
    bmcservicedesk__startdate__c text,
    CONSTRAINT sf_document_pkey PRIMARY KEY (id)
);
