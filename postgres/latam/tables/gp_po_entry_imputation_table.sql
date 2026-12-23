-- latam.gp_po_entry_imputation_table - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.gp_po_entry_imputation_table (
    id character varying(18) NOT NULL,
    ownerid character varying(18),
    isdeleted boolean,
    name character varying(80),
    createddate timestamp(0) with time zone,
    createdbyid character varying(18),
    lastmodifieddate timestamp(0) with time zone,
    lastmodifiedbyid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    bmcrf_descripcion__c character varying(255),
    bmcrf_id_activo__c character varying(255),
    bmcrf_importe__c character varying(255),
    bmcrf_imputacion__c character varying(255),
    bmcrf_lm_aux__c character varying(255),
    bmcrf_linked_invoice__c character varying(18),
    bmcrf_observaciones__c character varying(255),
    bmcrf_linked_invoices__c character varying(1300),
    CONSTRAINT gp_po_entry_imputation_table_pkey PRIMARY KEY (id)
);
