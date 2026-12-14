-- =====================================================================
-- latam_v3.udt_invoice_rospbu_details_result - RESPONSE type: stored ROSPBU detail values of one invoice that the invoice /
-- rospbu_fields parts do not carry (H-PB-PD-001). Element of udt_invoice_detail_result.rospbu_details (DETAIL only; not in the list).
-- User references are jsonb {id, name} (NULL when not set). Plain keys are the latam_v3.rospbu_invoices column names.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_invoice_rospbu_details_result AS (
    document_type             varchar(100),
    sub_process               varchar(100),
    record_type               varchar(100),
    exception_category        varchar(100),
    exception_comment         text,
    pending_exception_comment text,
    rejection_category        varchar(100),
    reject_reason             text,
    approver_comments         text,
    flow_turn_down            boolean,
    urgent                    boolean,
    is_exception              boolean,
    is_pending_exception      boolean,
    contains_vat              boolean,
    advance_payment           boolean,
    advance_number            varchar(255),
    authorization_code        varchar(255),
    control_code              varchar(255),
    exempt_amount             numeric(18,2),
    discount_amount           numeric(18,2),
    accounting_account        varchar(255),
    ab_number                 varchar(255),
    cuit_ab_number            varchar(255),
    client_email              varchar(255),
    email_subject             varchar(255),
    receiving_company         varchar(255),
    service_request_id        varchar(255),
    of_number                 numeric(18,0),
    payment_term              numeric(18,0),
    benef_alternativo         varchar(100),
    benef_alternativo_name    text,
    bu_user                   jsonb,   -- {id, name}
    coding_user               jsonb,   -- {id, name}
    approver                  jsonb,   -- {id, name}
    "user"                    jsonb,   -- {id, name}  (column user_id, Salesforce "User")
    of_approver_1             jsonb,   -- {id, name}
    of_approver_2             jsonb,   -- {id, name}
    of_approver_3             jsonb,   -- {id, name}
    of_approver_4             jsonb,   -- {id, name}
    of_approver_5             jsonb,   -- {id, name}
    of_approver_6             jsonb,   -- {id, name}
    of_approver_7             jsonb,   -- {id, name}
    of_approver_8             jsonb,   -- {id, name}
    of_approver_9             jsonb,   -- {id, name}
    of_approver_10             jsonb   -- {id, name}  (OF Approver 10)
);
