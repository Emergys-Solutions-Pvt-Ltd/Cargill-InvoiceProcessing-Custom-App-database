-- =====================================================================
-- latam_v3.udt_invoice_sjo_details_result - RESPONSE type: stored SJO detail values of one invoice
-- Element of udt_invoice_detail_result.sjo_details (DETAIL only; the list does not carry it).
-- User references are jsonb {id, name} (NULL when not set). Plain keys are the latam_v3.sjo_invoices column names.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_invoice_sjo_details_result AS (
    document_type            varchar(100),
    sub_process              varchar(100),
    of_number                numeric(18,0),
    general_comment          varchar(1000),
    exception_category       varchar(100),
    exception_comment        text,
    pending_exception_comment text,
    rejection_category       varchar(100),
    reject_reason            text,
    approver_comments        text,
    numero_documento         varchar(50),
    instruction              varchar(100),
    payment_term             numeric(18,2),
    payment_instrument       varchar(255),
    cuit_due_date            date,
    rfc_receptor             varchar(255),
    receiving_company        varchar(255),
    folio                    varchar(255),
    invoice_subtotal         numeric(18,2),
    payment_form             numeric(18,2),
    payment_method           varchar(255),
    status_ap                varchar(255),
    onbase_folder            varchar(255),
    bu_user                  jsonb,   -- {id, name}
    coding_user              jsonb,   -- {id, name}
    approver                 jsonb,   -- {id, name}
    of_approver              jsonb    -- {id, name}  (OF Approver 1)
);
