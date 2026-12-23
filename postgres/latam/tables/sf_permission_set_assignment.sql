-- latam.sf_permission_set_assignment - Salesforce sheet table (columns = the Excel sheet headers, typed per the Salesforce metadata). Loaded from Salesforce; read and written by the app through latam.vw_* views and usp_* functions.
-- Depends on: nothing
CREATE TABLE IF NOT EXISTS latam.sf_permission_set_assignment (
    id text NOT NULL,
    permissionsetid text,
    permissionsetgroupid text,
    assigneeid text,
    systemmodstamp text,
    expirationdate text,
    isactive text,
    isrevoked text,
    CONSTRAINT sf_permission_set_assignment_pkey PRIMARY KEY (id)
);
