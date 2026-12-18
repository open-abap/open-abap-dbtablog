CLASS ltcl_scu3_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS setup.
    METHODS logging_and_dynamic_reader FOR TESTING RAISING cx_static_check.
    METHODS update_images_and_field_rows FOR TESTING RAISING cx_static_check.
    METHODS filters_errors_and_rtti FOR TESTING RAISING cx_static_check.
    METHODS retrieve
      IMPORTING
        it_objects     TYPE tr_tabnames
        it_user_names  TYPE spers_ulst OPTIONAL
        iv_start_date  TYPE d
        iv_start_time  TYPE t
        iv_end_date    TYPE d
        iv_end_time    TYPE t
      RETURNING
        VALUE(ro_logs) TYPE REF TO data.
ENDCLASS.

CLASS ltcl_scu3_test IMPLEMENTATION.
  METHOD setup.
    DELETE FROM zdbtablog_logged.
    DELETE FROM zdbtablog_indep.
    DELETE FROM zdbtablog_nolog.
    DELETE FROM dbtablog.
  ENDMETHOD.

  METHOD retrieve.
    DATA lv_class TYPE string VALUE 'CL_STAB_DBLOG_UTILITY'.
    DATA lv_method TYPE string VALUE 'RETRIEVE_LOGS'.
    DATA lt_bindings TYPE abap_parmbind_tab.
    DATA ls_binding TYPE abap_parmbind.
    DATA lt_objects TYPE tr_tabnames.
    DATA lt_users TYPE spers_ulst.
    DATA lv_start_date TYPE d.
    DATA lv_start_time TYPE t.
    DATA lv_end_date TYPE d.
    DATA lv_end_time TYPE t.
    DATA lv_true TYPE abap_bool VALUE abap_true.
    DATA lv_false TYPE abap_bool VALUE abap_false.

    lt_objects = it_objects.
    lt_users = it_user_names.
    lv_start_date = iv_start_date.
    lv_start_time = iv_start_time.
    lv_end_date = iv_end_date.
    lv_end_time = iv_end_time.

    CLEAR ls_binding.
    ls_binding-name = 'IT_OBJECTS'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lt_objects INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IT_USER_NAMES'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lt_users INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_START_DATE'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_start_date INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_START_TIME'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_start_time INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_END_DATE'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_end_date INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_END_TIME'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_end_time INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_TABLES_ONLY'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_true INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_READ_ARCHIVE_DATA'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_false INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_ALV_OUTPUT'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_false INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'EO_OUTTAB'.
    ls_binding-kind = cl_abap_objectdescr=>exporting.
    GET REFERENCE OF ro_logs INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_bindings.

    CALL METHOD (lv_class)=>(lv_method) PARAMETER-TABLE lt_bindings.
  ENDMETHOD.

  METHOD logging_and_dynamic_reader.
    DATA ls_logged TYPE zdbtablog_logged.
    DATA ls_indep TYPE zdbtablog_indep.
    DATA ls_unlogged TYPE zdbtablog_nolog.
    DATA lt_objects TYPE tr_tabnames.
    DATA lt_users TYPE spers_ulst.
    DATA lr_logs TYPE REF TO data.
    DATA lv_count TYPE i.
    DATA lv_logkey TYPE dbtablog-logkey.
    DATA lv_logid TYPE dbtablog-logid.
    DATA lv_logdate TYPE dbtablog-logdate.
    DATA lv_logtime TYPE dbtablog-logtime.
    DATA lv_client_100_found TYPE abap_bool.
    DATA lv_client_200_found TYPE abap_bool.
    DATA lt_log_rows TYPE STANDARD TABLE OF dbtablog WITH EMPTY KEY.
    DATA ls_db_log TYPE dbtablog.
    FIELD-SYMBOLS <lt_logs> TYPE ANY TABLE.
    FIELD-SYMBOLS <ls_log> TYPE any.
    FIELD-SYMBOLS <lv_optype> TYPE any.
    FIELD-SYMBOLS <lv_date> TYPE any.
    FIELD-SYMBOLS <lv_time> TYPE any.
    FIELD-SYMBOLS <lv_id> TYPE any.
    FIELD-SYMBOLS <lv_field> TYPE any.

    ls_logged-mandt = '100'.
    ls_logged-item_id = '0001'.
    ls_logged-text_value = 'one'.
    ls_logged-num_value = '007'.
    ls_logged-count_value = 41.
    ls_logged-amount = '123.45'.
    INSERT zdbtablog_logged FROM @ls_logged.
    ls_logged-mandt = '200'.
    INSERT zdbtablog_logged FROM @ls_logged.
    ls_unlogged-mandt = '100'.
    ls_unlogged-item_id = '0001'.
    ls_unlogged-text_value = 'quiet'.
    INSERT zdbtablog_nolog FROM @ls_unlogged.
    ls_indep-item_id = 'I001'.
    ls_indep-text_value = 'without'.
    INSERT zdbtablog_indep FROM @ls_indep.

    SELECT COUNT(*) FROM dbtablog INTO @lv_count WHERE tabname = 'ZDBTABLOG_LOGGED'.
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 2 ).
    SELECT COUNT(*) FROM dbtablog INTO @lv_count WHERE tabname = 'ZDBTABLOG_NOLOG'.
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
    SELECT logdate, logtime, logid, tabname, logkey, username FROM dbtablog
      INTO CORRESPONDING FIELDS OF TABLE @lt_log_rows
      WHERE tabname = 'ZDBTABLOG_LOGGED'
      ORDER BY logdate, logtime, logid.

    READ TABLE lt_log_rows INDEX 1 INTO ls_db_log.
    cl_abap_unit_assert=>assert_subrc( ).
    lv_logdate = ls_db_log-logdate.
    lv_logtime = ls_db_log-logtime.
    APPEND ls_db_log-username TO lt_users.
    CLEAR lv_count.
    LOOP AT lt_log_rows INTO ls_db_log WHERE logdate = lv_logdate AND logtime = lv_logtime.
      lv_count = lv_count + 1.
    ENDLOOP.
    APPEND CONV tabname( 'ZDBTABLOG_LOGGED' ) TO lt_objects.
    lr_logs = retrieve(
      it_objects = lt_objects
      it_user_names = lt_users
      iv_start_date = lv_logdate
      iv_start_time = lv_logtime
      iv_end_date = lv_logdate
      iv_end_time = lv_logtime ).
    ASSIGN lr_logs->* TO <lt_logs>.
    cl_abap_unit_assert=>assert_equals( act = lines( <lt_logs> ) exp = lv_count ).

    CLEAR lt_users.
    lr_logs = retrieve(
      it_objects = lt_objects
      iv_start_date = '00000000'
      iv_start_time = '000000'
      iv_end_date = '99991231'
      iv_end_time = '235959' ).
    ASSIGN lr_logs->* TO <lt_logs>.
    cl_abap_unit_assert=>assert_equals( act = lines( <lt_logs> ) exp = 2 ).
    LOOP AT <lt_logs> ASSIGNING <ls_log>.
      ASSIGN COMPONENT 'TLOG_OPTYPE' OF STRUCTURE <ls_log> TO <lv_optype>.
      cl_abap_unit_assert=>assert_equals( act = <lv_optype> exp = 'I' ).
      ASSIGN COMPONENT 'TLOG_LOGDATE' OF STRUCTURE <ls_log> TO <lv_date>.
      ASSIGN COMPONENT 'TLOG_LOGTIME' OF STRUCTURE <ls_log> TO <lv_time>.
      ASSIGN COMPONENT 'LOGID' OF STRUCTURE <ls_log> TO <lv_id>.
      lv_logdate = <lv_date>.
      lv_logtime = <lv_time>.
      lv_logid = <lv_id>.
      READ TABLE lt_log_rows INTO ls_db_log
        WITH KEY logdate = lv_logdate logtime = lv_logtime logid = lv_logid.
      lv_logkey = ls_db_log-logkey.
      CASE lv_logkey(3).
        WHEN '100'.
          lv_client_100_found = abap_true.
        WHEN '200'.
          lv_client_200_found = abap_true.
        WHEN OTHERS.
          cl_abap_unit_assert=>fail( 'LOGKEY must start with the record client' ).
      ENDCASE.
      ASSIGN COMPONENT 'TEXT_VALUE' OF STRUCTURE <ls_log> TO <lv_field>.
      cl_abap_unit_assert=>assert_equals( act = <lv_field> exp = 'one' ).
      ASSIGN COMPONENT 'NUM_VALUE' OF STRUCTURE <ls_log> TO <lv_field>.
      cl_abap_unit_assert=>assert_equals( act = <lv_field> exp = '007' ).
      ASSIGN COMPONENT 'COUNT_VALUE' OF STRUCTURE <ls_log> TO <lv_field>.
      cl_abap_unit_assert=>assert_equals( act = <lv_field> exp = 41 ).
      ASSIGN COMPONENT 'AMOUNT' OF STRUCTURE <ls_log> TO <lv_field>.
      cl_abap_unit_assert=>assert_equals( act = <lv_field> exp = '123.45' ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lv_client_100_found exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = lv_client_200_found exp = abap_true ).

    CLEAR lt_objects.
    APPEND CONV tabname( 'ZDBTABLOG_INDEP' ) TO lt_objects.
    lr_logs = retrieve(
      it_objects = lt_objects
      iv_start_date = '00000000'
      iv_start_time = '000000'
      iv_end_date = '99991231'
      iv_end_time = '235959' ).
    ASSIGN lr_logs->* TO <lt_logs>.
    cl_abap_unit_assert=>assert_equals( act = lines( <lt_logs> ) exp = 1 ).
  ENDMETHOD.

  METHOD update_images_and_field_rows.
    DATA ls_logged TYPE zdbtablog_logged.
    DATA lt_objects TYPE tr_tabnames.
    DATA lr_logs TYPE REF TO data.
    DATA lr_change_rows TYPE REF TO data.
    DATA lo_object TYPE REF TO object.
    DATA lo_interface TYPE REF TO if_stab_table_change_logs.
    DATA lt_constructor_bindings TYPE abap_parmbind_tab.
    DATA lt_method_bindings TYPE abap_parmbind_tab.
    DATA ls_binding TYPE abap_parmbind.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    DATA lo_classdescr TYPE REF TO cl_abap_classdescr.
    DATA ls_method TYPE abap_methdescr.
    DATA ls_parameter TYPE abap_parmdescr.
    DATA lv_old_count TYPE i.
    DATA lv_new_count TYPE i.
    DATA lv_update_change_count TYPE i.
    DATA lv_insert_change_count TYPE i.
    DATA lv_delete_change_count TYPE i.
    DATA lv_change_field TYPE string.
    DATA lv_change_type TYPE c LENGTH 1.
    DATA lv_class_name TYPE string VALUE 'CL_STAB_TABLE_CHANGE_LOGS'.
    DATA lv_method_name TYPE string VALUE 'GET_TABLE_CHANGE_LOGS'.
    DATA lv_returning_parameter TYPE string.
    DATA lv_optimized_output TYPE abap_bool VALUE abap_false.
    DATA lv_object_name TYPE ob_object VALUE 'ZDBTABLOG_LOGGED'.
    FIELD-SYMBOLS <lt_logs> TYPE ANY TABLE.
    FIELD-SYMBOLS <lt_changes> TYPE ANY TABLE.
    FIELD-SYMBOLS <ls_log> TYPE any.
    FIELD-SYMBOLS <ls_change> TYPE any.
    FIELD-SYMBOLS <lv_optype> TYPE any.
    FIELD-SYMBOLS <lv_text> TYPE any.
    FIELD-SYMBOLS <lv_field_name> TYPE any.
    FIELD-SYMBOLS <lv_change_type> TYPE any.

    ls_logged-mandt = '100'.
    ls_logged-item_id = '0001'.
    ls_logged-text_value = 'before'.
    ls_logged-num_value = '007'.
    ls_logged-count_value = 41.
    ls_logged-amount = '123.45'.
    INSERT zdbtablog_logged FROM @ls_logged.
    ls_logged-text_value = 'updated'.
    UPDATE zdbtablog_logged FROM @ls_logged.
    ls_logged-text_value = 'latest'.
    UPDATE zdbtablog_logged FROM @ls_logged.

    ls_logged-item_id = '0002'.
    ls_logged-text_value = 'modified'.
    MODIFY zdbtablog_logged FROM @ls_logged.
    ls_logged-item_id = '0003'.
    ls_logged-text_value = 'delete'.
    INSERT zdbtablog_logged FROM @ls_logged.
    DELETE FROM zdbtablog_logged WHERE item_id = '0003'.

    APPEND CONV tabname( 'ZDBTABLOG_LOGGED' ) TO lt_objects.
    lr_logs = retrieve(
      it_objects = lt_objects
      iv_start_date = '00000000'
      iv_start_time = '000000'
      iv_end_date = '99991231'
      iv_end_time = '235959' ).
    ASSIGN lr_logs->* TO <lt_logs>.
    LOOP AT <lt_logs> ASSIGNING <ls_log>.
      ASSIGN COMPONENT 'TLOG_OPTYPE' OF STRUCTURE <ls_log> TO <lv_optype>.
      CASE <lv_optype>.
        WHEN 'O'.
          ASSIGN COMPONENT 'TEXT_VALUE' OF STRUCTURE <ls_log> TO <lv_text>.
          IF <lv_text> = 'before' OR <lv_text> = 'updated'.
            lv_old_count = lv_old_count + 1.
          ENDIF.
        WHEN 'N'.
          ASSIGN COMPONENT 'TEXT_VALUE' OF STRUCTURE <ls_log> TO <lv_text>.
          IF <lv_text> = 'updated' OR <lv_text> = 'latest'.
            lv_new_count = lv_new_count + 1.
          ENDIF.
      ENDCASE.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lv_old_count exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lv_new_count exp = 2 ).

    CLEAR ls_binding.
    ls_binding-name = 'IO_CHANGE_LOGS'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lr_logs INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_constructor_bindings.
    CLEAR ls_binding.
    ls_binding-name = 'IV_OBJECT_NAME'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_object_name INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_constructor_bindings.
    CREATE OBJECT lo_object TYPE (lv_class_name) PARAMETER-TABLE lt_constructor_bindings.
    lo_interface ?= lo_object.
    lo_type = cl_abap_typedescr=>describe_by_object_ref( p_object_ref = lo_object ).
    lo_classdescr ?= lo_type.
    READ TABLE lo_classdescr->methods INTO ls_method
      WITH KEY name = 'IF_STAB_TABLE_CHANGE_LOGS~GET_TABLE_CHANGE_LOGS'.
    cl_abap_unit_assert=>assert_subrc( ).
    READ TABLE ls_method-parameters INTO ls_parameter
      WITH KEY parm_kind = cl_abap_objectdescr=>returning.
    cl_abap_unit_assert=>assert_subrc( ).
    lv_returning_parameter = ls_parameter-name.

    CLEAR ls_binding.
    ls_binding-name = 'IV_GET_OPTIMIZED_OUTPUT'.
    ls_binding-kind = cl_abap_objectdescr=>importing.
    GET REFERENCE OF lv_optimized_output INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_method_bindings.
    CLEAR ls_binding.
    ls_binding-name = lv_returning_parameter.
    ls_binding-kind = cl_abap_objectdescr=>returning.
    GET REFERENCE OF lr_change_rows INTO ls_binding-value.
    INSERT ls_binding INTO TABLE lt_method_bindings.
    CALL METHOD lo_interface->(lv_method_name) PARAMETER-TABLE lt_method_bindings.

    ASSIGN lr_change_rows->* TO <lt_changes>.
    LOOP AT <lt_changes> ASSIGNING <ls_change>.
      ASSIGN COMPONENT 'CHANGE_TYPE' OF STRUCTURE <ls_change> TO <lv_change_type>.
      ASSIGN COMPONENT 'TLOG_FIELD_NAME' OF STRUCTURE <ls_change> TO <lv_field_name>.
      lv_change_type = <lv_change_type>.
      lv_change_field = <lv_field_name>.
      CASE lv_change_type.
        WHEN 'U'.
          cl_abap_unit_assert=>assert_equals( act = lv_change_field exp = 'TEXT_VALUE' ).
          lv_update_change_count = lv_update_change_count + 1.
        WHEN 'I'.
          lv_insert_change_count = lv_insert_change_count + 1.
        WHEN 'D'.
          lv_delete_change_count = lv_delete_change_count + 1.
      ENDCASE.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lv_update_change_count exp = 2 ).
    cl_abap_unit_assert=>assert_not_initial( lv_insert_change_count ).
    cl_abap_unit_assert=>assert_not_initial( lv_delete_change_count ).

  ENDMETHOD.

  METHOD filters_errors_and_rtti.
    DATA ls_logged TYPE zdbtablog_logged.
    DATA lt_objects TYPE tr_tabnames.
    DATA lt_users TYPE spers_ulst.
    DATA lr_logs TYPE REF TO data.
    DATA lv_future_date TYPE d VALUE '99991231'.
    DATA lv_error_text TYPE string.
    DATA lo_error TYPE REF TO cx_root.
    FIELD-SYMBOLS <lt_logs> TYPE ANY TABLE.

    ls_logged-mandt = '100'.
    ls_logged-item_id = '0001'.
    ls_logged-text_value = 'filter'.
    ls_logged-num_value = '001'.
    ls_logged-count_value = 1.
    ls_logged-amount = '1.00'.
    INSERT zdbtablog_logged FROM @ls_logged.
    APPEND CONV tabname( 'ZDBTABLOG_LOGGED' ) TO lt_objects.
    APPEND 'NO_SUCH_USER' TO lt_users.
    lr_logs = retrieve(
      it_objects = lt_objects
      it_user_names = lt_users
      iv_start_date = '00000000'
      iv_start_time = '000000'
      iv_end_date = '99991231'
      iv_end_time = '235959' ).
    ASSIGN lr_logs->* TO <lt_logs>.
    cl_abap_unit_assert=>assert_equals( act = lines( <lt_logs> ) exp = 0 ).

    CLEAR lt_users.
    lr_logs = retrieve(
      it_objects = lt_objects
      iv_start_date = lv_future_date
      iv_start_time = '000000'
      iv_end_date = lv_future_date
      iv_end_time = '235959' ).
    ASSIGN lr_logs->* TO <lt_logs>.
    cl_abap_unit_assert=>assert_equals( act = lines( <lt_logs> ) exp = 0 ).

    CLEAR lt_objects.
    APPEND CONV tabname( 'ZDBTABLOG_NOLOG' ) TO lt_objects.
    TRY.
        retrieve(
          it_objects = lt_objects
          iv_start_date = '00000000'
          iv_start_time = '000000'
          iv_end_date = '99991231'
          iv_end_time = '235959' ).
        cl_abap_unit_assert=>fail( 'Expected CX_STAB_LOGGING_NOT_ENABLED' ).
      CATCH cx_stab_logging_not_enabled INTO lo_error.
        lv_error_text = lo_error->get_text( ).
        cl_abap_unit_assert=>assert_not_initial( lv_error_text ).
    ENDTRY.

    CLEAR lt_objects.
    APPEND 'ZUNKNOWN_TABLE' TO lt_objects.
    TRY.
        retrieve(
          it_objects = lt_objects
          iv_start_date = '00000000'
          iv_start_time = '000000'
          iv_end_date = '99991231'
          iv_end_time = '235959' ).
        cl_abap_unit_assert=>fail( 'Expected CX_STAB_DBLOG_UTILITY for an unknown table' ).
      CATCH cx_stab_dblog_utility INTO lo_error.
        lv_error_text = lo_error->get_text( ).
        cl_abap_unit_assert=>assert_not_initial( lv_error_text ).
    ENDTRY.

    TRY.
        retrieve(
          it_objects = lt_objects
          iv_start_date = '20250102'
          iv_start_time = '000000'
          iv_end_date = '20250101'
          iv_end_time = '235959' ).
        cl_abap_unit_assert=>fail( 'Expected CX_STAB_DBLOG_UTILITY for a reversed interval' ).
      CATCH cx_stab_dblog_utility INTO lo_error.
        lv_error_text = lo_error->get_text( ).
        cl_abap_unit_assert=>assert_not_initial( lv_error_text ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
