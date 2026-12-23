-- latam.sf_group_member - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sf_group_member (
    id character varying(18) NOT NULL,
    groupid character varying(18),
    userorgroupid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    CONSTRAINT sf_group_member_pkey PRIMARY KEY (id)
);
