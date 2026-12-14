-- SJO: compatibility view vw_sjo_invoice_summary + invoice / SJO fields functions (files in dependency order).
\ir types/udt_sjo_invoice_input.sql
\ir types/udt_sjo_invoice_fields_result.sql
\ir types/udt_sjo_invoice_list_result.sql
\ir types/udt_sjo_invoice_detail_result.sql
\ir types/udt_sjo_code_result.sql
\ir types/udt_sjo_team_option_result.sql
\ir functions/ufn_sjo_as_date.sql
\ir views/vw_sjo_invoice_summary.sql
\ir functions/ufn_sjo_invoice_fields.sql
\ir functions/usp_sjo_cuit_ensure.sql
\ir functions/usp_sjo_invoice_list.sql
\ir functions/usp_sjo_invoice_get_by_code.sql
\ir functions/usp_sjo_invoice_create_batch.sql
\ir functions/usp_sjo_invoice_update_details.sql
\ir functions/usp_sjo_invoice_update_status.sql
\ir functions/usp_sjo_invoice_send_to_previous_team.sql
\ir functions/usp_sjo_invoice_sjo_fields_save.sql
