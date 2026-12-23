-- latam.sjo_invoice__history - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sjo_invoice__history (
    id character varying(18) NOT NULL,
    isdeleted boolean,
    parentid character varying(18),
    createdbyid character varying(18),
    createddate timestamp(0) with time zone,
    field character varying(255),
    datatype character varying(40),
    oldvalue text,
    newvalue text,
    CONSTRAINT sjo_invoice__history_pkey PRIMARY KEY (id)
);
