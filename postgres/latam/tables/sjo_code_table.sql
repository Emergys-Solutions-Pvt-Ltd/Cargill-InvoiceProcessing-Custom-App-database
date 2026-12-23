-- latam.sjo_code_table - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sjo_code_table (
    id character varying(18) NOT NULL,
    ownerid character varying(18),
    isdeleted boolean,
    name character varying(80),
    createddate timestamp(0) with time zone,
    createdbyid character varying(18),
    lastmodifieddate timestamp(0) with time zone,
    lastmodifiedbyid character varying(18),
    systemmodstamp timestamp(0) with time zone,
    sjo_amount__c numeric(18,2),
    sjo_cost_center__c character varying(255),
    sjo_description__c text,
    sjo_gl_account__c character varying(255),
    sjo_linked_invoice__c character varying(18),
    sjo_profit_center__c character varying(255),
    sjo_work_order__c text,
    CONSTRAINT sjo_code_table_pkey PRIMARY KEY (id)
);
