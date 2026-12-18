CLASS cl_stab_table_change_logs DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_stab_table_change_logs.
    METHODS constructor
      IMPORTING
        io_change_logs TYPE REF TO data
        iv_object_name TYPE ob_object.
  PRIVATE SECTION.
    DATA mo_change_logs TYPE REF TO data.
    DATA mv_object_name TYPE ob_object.
    METHODS append_field_change
      IMPORTING
        ir_log_row      TYPE REF TO data
        ir_old_data     TYPE REF TO data OPTIONAL
        ir_new_data     TYPE REF TO data OPTIONAL
        iv_field_name   TYPE string
        iv_change_type  TYPE c
        io_result_descr TYPE REF TO cl_abap_structdescr
      CHANGING
        ct_result       TYPE ANY TABLE.
ENDCLASS.

CLASS cl_stab_table_change_logs IMPLEMENTATION.
  METHOD constructor.
    mo_change_logs = io_change_logs.
    mv_object_name = iv_object_name.
  ENDMETHOD.

  METHOD append_field_change.
    DATA lo_source_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_source_struct TYPE REF TO cl_abap_structdescr.
    DATA lt_fields TYPE ddfields.
    DATA ls_field TYPE dfies.
    DATA lr_result TYPE REF TO data.
    FIELD-SYMBOLS <ls_result> TYPE any.
    FIELD-SYMBOLS <ls_log> TYPE any.
    FIELD-SYMBOLS <ls_old> TYPE any.
    FIELD-SYMBOLS <ls_new> TYPE any.
    FIELD-SYMBOLS <lv_result> TYPE any.
    FIELD-SYMBOLS <lv_source> TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.

    CREATE DATA lr_result TYPE HANDLE io_result_descr.
    ASSIGN lr_result->* TO <ls_result>.
    ASSIGN ir_log_row->* TO <ls_log>.
    ASSIGN COMPONENT 'TLOG_LOGDATE' OF STRUCTURE <ls_log> TO <lv_source>.
    ASSIGN COMPONENT 'TLOG_LOGDATE' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = <lv_source>.
    ASSIGN COMPONENT 'TLOG_LOGTIME' OF STRUCTURE <ls_log> TO <lv_source>.
    ASSIGN COMPONENT 'TLOG_LOGTIME' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = <lv_source>.
    ASSIGN COMPONENT 'TLOG_USERNAME' OF STRUCTURE <ls_log> TO <lv_source>.
    ASSIGN COMPONENT 'TLOG_USERNAME' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = <lv_source>.
    ASSIGN COMPONENT 'TCODE' OF STRUCTURE <ls_log> TO <lv_source>.
    ASSIGN COMPONENT 'TCODE' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = <lv_source>.
    ASSIGN COMPONENT 'PROGNAME' OF STRUCTURE <ls_log> TO <lv_source>.
    ASSIGN COMPONENT 'PROGNAME' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = <lv_source>.
    ASSIGN COMPONENT 'CHANGE_TYPE' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = iv_change_type.
    ASSIGN COMPONENT 'TLOG_FIELD_NAME' OF STRUCTURE <ls_result> TO <lv_result>.
    <lv_result> = iv_field_name.

    IF ir_old_data IS BOUND.
      ASSIGN ir_old_data->* TO <ls_old>.
      ASSIGN COMPONENT iv_field_name OF STRUCTURE <ls_old> TO <lv_source>.
      ASSIGN COMPONENT 'OLD_VALUE' OF STRUCTURE <ls_result> TO <lv_result>.
      <lv_result> = <lv_source>.
    ENDIF.
    IF ir_new_data IS BOUND.
      ASSIGN ir_new_data->* TO <ls_new>.
      ASSIGN COMPONENT iv_field_name OF STRUCTURE <ls_new> TO <lv_source>.
      ASSIGN COMPONENT 'NEW_VALUE' OF STRUCTURE <ls_result> TO <lv_result>.
      <lv_result> = <lv_source>.
    ENDIF.

    lo_source_descr = cl_abap_typedescr=>describe_by_name( p_name = mv_object_name ).
    lo_source_struct ?= lo_source_descr.
    lt_fields = lo_source_struct->get_ddic_field_list( ).
    LOOP AT lt_fields INTO ls_field WHERE keyflag = abap_true AND fieldname <> 'MANDT'.
      ASSIGN COMPONENT ls_field-fieldname OF STRUCTURE <ls_result> TO <lv_result>.
      IF ir_old_data IS BOUND.
        ASSIGN COMPONENT ls_field-fieldname OF STRUCTURE <ls_old> TO <lv_source>.
      ELSE.
        ASSIGN COMPONENT ls_field-fieldname OF STRUCTURE <ls_new> TO <lv_source>.
      ENDIF.
      <lv_result> = <lv_source>.
    ENDLOOP.
    INSERT <ls_result> INTO TABLE ct_result.
  ENDMETHOD.

  METHOD if_stab_table_change_logs~get_table_change_logs.
    DATA lo_log_table_descr TYPE REF TO cl_abap_tabledescr.
    DATA lo_log_line_type TYPE REF TO cl_abap_datadescr.
    DATA lo_log_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_source_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_source_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_table_descr TYPE REF TO cl_abap_tabledescr.
    DATA lo_result_descr TYPE REF TO cl_abap_structdescr.
    DATA lo_result_table TYPE REF TO cl_abap_tabledescr.
    DATA lt_result_components TYPE cl_abap_structdescr=>component_table.
    DATA lt_log_components TYPE cl_abap_structdescr=>component_table.
    DATA lt_source_components TYPE cl_abap_structdescr=>component_table.
    DATA lt_fields TYPE ddfields.
    DATA ls_component TYPE cl_abap_structdescr=>component.
    DATA ls_field TYPE dfies.
    DATA lv_optype TYPE c LENGTH 1.
    DATA lv_candidate_optype TYPE c LENGTH 1.
    DATA lv_same_log TYPE abap_bool.
    DATA lv_field_name TYPE string.
    DATA lt_compare_names TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA lr_old_data TYPE REF TO data.
    DATA lr_new_data TYPE REF TO data.
    DATA lr_before_log TYPE REF TO data.
    DATA lr_candidate_log TYPE REF TO data.
    DATA lr_log_copy TYPE REF TO data.
    DATA lr_record_copy TYPE REF TO data.
    FIELD-SYMBOLS <lt_logs> TYPE ANY TABLE.
    FIELD-SYMBOLS <lt_result> TYPE ANY TABLE.
    FIELD-SYMBOLS <ls_log> TYPE any.
    FIELD-SYMBOLS <ls_candidate> TYPE any.
    FIELD-SYMBOLS <ls_old> TYPE any.
    FIELD-SYMBOLS <ls_new> TYPE any.
    FIELD-SYMBOLS <ls_log_copy> TYPE any.
    FIELD-SYMBOLS <ls_candidate_copy> TYPE any.
    FIELD-SYMBOLS <lv_optype> TYPE any.
    FIELD-SYMBOLS <lv_candidate> TYPE any.
    FIELD-SYMBOLS <lv_left> TYPE any.
    FIELD-SYMBOLS <lv_right> TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.

    lo_log_table_descr ?= cl_abap_typedescr=>describe_by_data_ref( p_data_ref = mo_change_logs ).
    lo_log_line_type ?= lo_log_table_descr->get_table_line_type( ).
    lo_log_struct ?= lo_log_line_type.
    lt_log_components = lo_log_struct->get_components( ).
    lo_source_descr = cl_abap_typedescr=>describe_by_name( p_name = mv_object_name ).
    lo_source_struct ?= lo_source_descr.
    lt_source_components = lo_source_struct->get_components( ).
    lt_fields = lo_source_struct->get_ddic_field_list( ).

    APPEND VALUE #( name = 'TLOG_LOGDATE' type = cl_abap_elemdescr=>get_d( ) ) TO lt_result_components.
    APPEND VALUE #( name = 'TLOG_LOGTIME' type = cl_abap_elemdescr=>get_t( ) ) TO lt_result_components.
    APPEND VALUE #( name = 'TLOG_USERNAME' type = cl_abap_elemdescr=>get_c( p_length = 12 ) ) TO lt_result_components.
    APPEND VALUE #( name = 'TCODE' type = cl_abap_elemdescr=>get_c( p_length = 20 ) ) TO lt_result_components.
    APPEND VALUE #( name = 'PROGNAME' type = cl_abap_elemdescr=>get_c( p_length = 40 ) ) TO lt_result_components.
    APPEND VALUE #( name = 'CHANGE_TYPE' type = cl_abap_elemdescr=>get_c( p_length = 1 ) ) TO lt_result_components.
    APPEND VALUE #( name = 'TLOG_FIELD_NAME' type = cl_abap_elemdescr=>get_c( p_length = 30 ) ) TO lt_result_components.
    APPEND VALUE #( name = 'OLD_VALUE' type = cl_abap_elemdescr=>get_string( ) ) TO lt_result_components.
    APPEND VALUE #( name = 'NEW_VALUE' type = cl_abap_elemdescr=>get_string( ) ) TO lt_result_components.
    LOOP AT lt_fields INTO ls_field WHERE keyflag = abap_true AND fieldname <> 'MANDT'.
      CLEAR ls_component.
      ls_component-name = ls_field-fieldname.
      ls_component-type = lo_source_struct->get_component_type( p_name = ls_field-fieldname ).
      APPEND ls_component TO lt_result_components.
    ENDLOOP.
    lo_result_descr = cl_abap_structdescr=>create( p_components = lt_result_components ).
    lo_result_table = cl_abap_tabledescr=>create(
      p_line_type = lo_result_descr
      p_table_kind = cl_abap_tabledescr=>tablekind_std
      p_key_kind = cl_abap_tabledescr=>keydefkind_empty ).
    CREATE DATA ro_change_logs TYPE HANDLE lo_result_table.
    ASSIGN mo_change_logs->* TO <lt_logs>.
    ASSIGN ro_change_logs->* TO <lt_result>.

    APPEND 'TLOG_LOGDATE' TO lt_compare_names.
    APPEND 'TLOG_LOGTIME' TO lt_compare_names.
    APPEND 'LOGID' TO lt_compare_names.
    LOOP AT <lt_logs> ASSIGNING <ls_log>.
      ASSIGN COMPONENT 'TLOG_OPTYPE' OF STRUCTURE <ls_log> TO <lv_optype>.
      lv_optype = <lv_optype>.
      CASE lv_optype.
        WHEN 'O'.
          CREATE DATA lr_before_log TYPE HANDLE lo_log_struct.
          ASSIGN lr_before_log->* TO <ls_log_copy>.
          <ls_log_copy> = <ls_log>.
          lr_old_data = lr_before_log.
          CLEAR lr_new_data.
          LOOP AT <lt_logs> ASSIGNING <ls_candidate>.
            ASSIGN COMPONENT 'TLOG_OPTYPE' OF STRUCTURE <ls_candidate> TO <lv_candidate>.
            lv_candidate_optype = <lv_candidate>.
            IF lv_candidate_optype <> 'N'.
              CONTINUE.
            ENDIF.
            lv_same_log = abap_true.
            LOOP AT lt_compare_names INTO lv_field_name.
              ASSIGN COMPONENT lv_field_name OF STRUCTURE <ls_log> TO <lv_left>.
              ASSIGN COMPONENT lv_field_name OF STRUCTURE <ls_candidate> TO <lv_right>.
              IF <lv_left> <> <lv_right>.
                lv_same_log = abap_false.
              ENDIF.
            ENDLOOP.
            IF lv_same_log = abap_true.
              CREATE DATA lr_candidate_log TYPE HANDLE lo_log_struct.
              ASSIGN lr_candidate_log->* TO <ls_candidate_copy>.
              <ls_candidate_copy> = <ls_candidate>.
              lr_new_data = lr_candidate_log.
              EXIT.
            ENDIF.
          ENDLOOP.
          IF lr_new_data IS BOUND.
            ASSIGN lr_old_data->* TO <ls_old>.
            ASSIGN lr_new_data->* TO <ls_new>.
            LOOP AT lt_source_components INTO ls_component WHERE name <> 'MANDT'.
              READ TABLE lt_fields INTO ls_field WITH KEY fieldname = ls_component-name.
              IF sy-subrc = 0 AND ls_field-keyflag = abap_true.
                CONTINUE.
              ENDIF.
              ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_old> TO <lv_left>.
              ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_new> TO <lv_right>.
              IF <lv_left> <> <lv_right>.
                append_field_change(
                  EXPORTING
                    ir_log_row = lr_before_log
                    ir_old_data = lr_old_data
                    ir_new_data = lr_new_data
                    iv_field_name = ls_component-name
                    iv_change_type = 'U'
                    io_result_descr = lo_result_descr
                  CHANGING
                    ct_result = <lt_result> ).
              ENDIF.
            ENDLOOP.
          ENDIF.
        WHEN 'I' OR 'D'.
          CREATE DATA lr_log_copy TYPE HANDLE lo_log_struct.
          ASSIGN lr_log_copy->* TO <ls_log_copy>.
          <ls_log_copy> = <ls_log>.
          lr_record_copy = lr_log_copy.
          LOOP AT lt_source_components INTO ls_component WHERE name <> 'MANDT'.
            READ TABLE lt_fields INTO ls_field WITH KEY fieldname = ls_component-name.
            IF sy-subrc = 0 AND ls_field-keyflag = abap_true.
              CONTINUE.
            ENDIF.
            CASE lv_optype.
              WHEN 'I'.
                append_field_change(
                  EXPORTING
                    ir_log_row = lr_log_copy
                    ir_new_data = lr_record_copy
                    iv_field_name = ls_component-name
                    iv_change_type = 'I'
                    io_result_descr = lo_result_descr
                  CHANGING
                    ct_result = <lt_result> ).
              WHEN 'D'.
                append_field_change(
                  EXPORTING
                    ir_log_row = lr_log_copy
                    ir_old_data = lr_record_copy
                    iv_field_name = ls_component-name
                    iv_change_type = 'D'
                    io_result_descr = lo_result_descr
                  CHANGING
                    ct_result = <lt_result> ).
            ENDCASE.
          ENDLOOP.
        WHEN OTHERS.
          CONTINUE.
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
