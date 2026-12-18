-- =====================================================================
-- latam_v3.udt_invoice_transition_result - RESPONSE type of latam_v3.usp_invoice_transition: the invoice after the move
-- history_id NULL when nothing changed (current status chosen without a comment).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_invoice_transition_result AS (
    invoice_id          uuid,
    invoice_code        varchar(60),
    status              varchar(60),
    stage               varchar(60),
    team_id             uuid,
    assigned_user_id    uuid,
    row_version         integer,
    history_id          uuid
);
