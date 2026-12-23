-- latam.sf_attachment - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sf_attachment (
    id character varying(18) NOT NULL,
    isdeleted boolean,
    parentid character varying(18),
    name character varying(255),
    isprivate boolean,
    contenttype character varying(120),
    bodylength integer,
    ownerid character varying(18),
    createddate timestamp(0) with time zone,
    createdbyid character varying(18),
    lastmodifieddate timestamp(0) with time zone,
    lastmodifiedbyid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    description character varying(500),
    isencrypted boolean,
    CONSTRAINT sf_attachment_pkey PRIMARY KEY (id)
);
