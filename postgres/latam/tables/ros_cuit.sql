-- latam.ros_cuit - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.ros_cuit (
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
    bmcrf_cuit__c character varying(50),
    bmcrf_vendor_name__c character varying(255),
    bmcrf_payement_term__c numeric(18,0),
    bmcrf_ab_number__c character varying(50),
    bmcrf_movetoprocessing_for_soe__c boolean,
    bmcrf_tc1_ab_number__c character varying(255),
    bmcrf_tc2_ab_number__c character varying(255),
    CONSTRAINT ros_cuit_pkey PRIMARY KEY (id)
);
