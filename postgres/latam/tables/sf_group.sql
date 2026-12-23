-- latam.sf_group - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sf_group (
    id character varying(18) NOT NULL,
    name character varying(40),
    developername character varying(80),
    relatedid character varying(18),
    type character varying(40),
    email character varying(255),
    ownerid character varying(18),
    doessendemailtomembers boolean,
    doesincludebosses boolean,
    createddate timestamp(0) with time zone,
    createdbyid character varying(18),
    lastmodifieddate timestamp(0) with time zone,
    lastmodifiedbyid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    description character varying(1332),
    CONSTRAINT sf_group_pkey PRIMARY KEY (id)
);
