# Common part: old `app` / `app_auth` tables -> LATAM_V2

Functions: `postgres/latam_v2/common/{auth,apps,settings,teams,lookups,master-data}`. "—" = no LATAM_V2 column.

## app_auth.users -> application_user
| old column | LATAM_V2 | note |
|---|---|---|
| id | application_user.user_id | uuid |
| username | application_user.user_email | no username column: username = email |
| name | application_user.user_name | |
| email | application_user.user_email | unique (lower) - the index also covers soft-deleted rows, so create restores a deleted user with the same email |
| role | application_user.user_type | 'Admin' / 'User' (NULL read as 'User') |
| status | application_user.is_active | 'Active' = true, 'Suspended' (or 'Inactive') = false |
| auth_provider | — | always returned as 'AD' (Entra ID SSO; the backend's existing value) |
| password_hash | — | always NULL (password sign-in not implemented yet) |
| last_login_at | — | usp_user_touch_last_login stores nothing, returns rows_affected 0 |
| created_at | application_user.app_created_at | app_created_by = acting user id |
| updated_at | — | |
| team_id | team_user_mapping (user_id, team_id, app_id) | one team per user and app; the user's "team" = most recently assigned active mapping (ties: GP, SJO, ROSPBU) |
| preferences.language | application_user.preferred_language | 'en' / 'es' |
| preferences.defaultViews | application_user.preferred_view | varchar(100), positional `'<GP view>,<SJO view>,<ROSPBU view>'`, each a uuid as 32 hex digits without hyphens or empty (max 98 chars). Read: ufn_user_preferences; write: ufn_user_default_views_encode; drop a deleted view: ufn_user_default_views_remove |
| (delete) | application_user.app_deleted_at / app_deleted_by | soft delete; the user's team_user_mapping rows are soft-deleted too |

## app_auth.user_applications -> application_user flags
| old | LATAM_V2 | note |
|---|---|---|
| (user_id, application GP) | application_user.has_gpp_access | assigned_apps keeps the old comma format 'GP,sjo,rospbu' |
| (user_id, application sjo) | application_user.has_sjo_access | |
| (user_id, application rospbu) | application_user.has_rospbu_access | |
| assigned_at | — | |

## app.applications / app.app_modules -> application_master
| old column | LATAM_V2 | note |
|---|---|---|
| applications.id / app_modules.id | application_master.app_id | module_id = application_id = app_id (one module per application) |
| applications.code | ufn_module_slug(app_code) | 'GP' / 'sjo' / 'rospbu' |
| applications.name | application_master.app_name | |
| applications.description | — | returned NULL |
| applications.db_schema | ufn_module_schema(app_code) | 'gpp' / 'sjo' / 'rospbu' |
| applications.is_active | application_master.is_active | + app_deleted_at IS NULL |
| app_modules.slug | ufn_module_slug(app_code) | the extra old modules (gpp, gp-tool, freight-processing, sjo-index-processing, ...) no longer exist |
| app_modules.name | application_master.app_name | |
| app_modules.invoice_prefix | upper(app_code) | |

## app.app_settings -> application_config
| old column | LATAM_V2 | note |
|---|---|---|
| module_id | application_config.app_id | |
| enable_notifications | application_config row config_key 'enable_notifications' | config_value 'true'/'false'; default true |
| max_invoices_limit | application_config row config_key 'max_invoices_limit' | integer text; default 100 |
| updated_at | — | returned as max(app_created_at) of the two rows |
| updated_by | application_config.app_created_by (rows created only) | no updated_by column |

## app.teams -> team_master
| old column | LATAM_V2 | note |
|---|---|---|
| id | team_master.team_id | |
| (global) | team_master.app_id | teams are per application now |
| code | team_master.team_code | required: made from the name when empty |
| name | team_master.team_name | |
| description | — | pending (DB team) |
| sort_order | — | pending (DB team); lists order by team_code |
| is_active | team_master.is_active | |
| created_at / updated_at | app_created_at / — | |

## app.app_team_members -> team_user_mapping + application_user
| old column | LATAM_V2 | note |
|---|---|---|
| id | team_user_mapping.team_user_id | |
| module_id | team_user_mapping.app_id | |
| team_id | team_user_mapping.team_id | |
| user_id | team_user_mapping.user_id | now required: the member must be an existing application_user (CA404 'No user with this email.') |
| name | application_user.user_name | |
| email | application_user.user_email | |
| alias | application_user.alias | per user, not per app membership |
| created_at | team_user_mapping.app_created_at | remove = soft delete (app_deleted_at) |

## app.vendors -> rospbu_cuit / sjo_cuit
| old column | LATAM_V2 | note |
|---|---|---|
| id | "Id" | varchar(18) (was uuid) |
| legal_name | "ROSPBU_Vendor_Name__c" / "SJO_Vendor_Name__c" | GP and ROSPBU use rospbu_cuit, SJO uses sjo_cuit |
| cuit | "Name" (CUIT ID) | |
| is_active | NOT "IsDeleted" AND app_deleted_at IS NULL | |

## app.country_stations -> picklist BMCRF_Country_Station__c (GP-Invoice)
| old column | LATAM_V2 | note |
|---|---|---|
| display_name | picklist_value_master.value_label | same list for every app |
| country_code, station_name, id | — | |

## app.statuses -> picklist_value_master (invoice status picklist of each app)
| old column | LATAM_V2 | note |
|---|---|---|
| id | picklist_value_id | |
| code | value_code | |
| name | value_label | |
| sort_order | display_order | unique per picklist |
| is_active | is_active | |
| color | — | returned NULL |
| description | — | |
| (new) | app_id / picklist_id | GP BMCRF_Status__c, SJO SJO_Estado__c, ROSPBU ROSPBU_Estado__c, object '<APP>-Invoice' only (ufn_invoice_picklist_id) |
| (new) | admin_added_flag | values added by the app = true (source_basis 'ADMIN_ADDED'); Salesforce values are read-only |

## app.countries / app.business_units / sjo.erp_systems -> country_master / business_unit_master / erp_master
| old column | LATAM_V2 | note |
|---|---|---|
| id | country_id / business_unit_id / erp_id | |
| code | country_code / business_unit_code / erp_code | unique (also over soft-deleted rows) |
| name | country_name / business_unit_name / erp_name | |
| description | — | returned NULL |
| sort_order | — | returned 0 |
| is_active | is_active | |
| created_at / updated_at | app_created_at / — | updated_at returned NULL |
| (new list) | currency_master (currency_id, currency_code, currency_name, is_active) | entity 'currencies' |

## app.master_data_entities -> ufn_master_data_entity_defs()
Fixed list in code: countries, business-units, teams (parent applications), statuses (parent applications),
erp-systems, currencies; 'applications' is a hidden read-only parent list.

## Old tables with no LATAM_V2 home (not ported)
| old table | note |
|---|---|
| app.states, app.cities, app.processes | no LATAM_V2 table; left out of the Configuration lists |
| app.business_unit_countries | country_business_unit_mapping exists (per app, empty) but usp_business_unit_save / usp_business_unit_country_list were not in scope |
| app.invoice_audit_log | no audit table |
| app.mailboxes, app.mailbox_emails, app.mailbox_email_attachments | mailbox / inbox not ported |
| app.integrations, app.integration_profiles, app.integration_sync_jobs, app.integration_sync_errors, app.integration_audit_log | integrations / sync not ported |
