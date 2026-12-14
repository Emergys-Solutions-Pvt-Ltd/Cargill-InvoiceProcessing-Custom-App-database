-- ROSPBU part of the LATAM_V2 port (files in dependency order: types, helpers, view, functions).
\ir types/udt_rospbu_invoice_input.sql
\ir types/udt_rospbu_invoice_list_result.sql
\ir types/udt_rospbu_invoice_detail_result.sql
\ir types/udt_rospbu_code_result.sql
\ir types/udt_rospbu_master_data_option_result.sql
\ir functions/ufn_rospbu_text_date.sql
\ir views/vw_rospbu_invoice_summary.sql
\ir functions/ufn_rospbu_invoice_fields.sql
\ir functions/usp_rospbu_invoice_list.sql
\ir functions/usp_rospbu_invoice_get_by_code.sql
\ir functions/usp_rospbu_invoice_create_batch.sql
\ir functions/usp_rospbu_invoice_update_details.sql
\ir functions/usp_rospbu_invoice_update_status.sql
\ir functions/usp_rospbu_invoice_send_to_previous_team.sql
