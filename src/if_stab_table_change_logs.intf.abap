INTERFACE if_stab_table_change_logs PUBLIC.
  METHODS get_table_change_logs
    IMPORTING
      iv_get_optimized_output TYPE abap_bool
    RETURNING
      VALUE(ro_change_logs)   TYPE REF TO data.
ENDINTERFACE.
