CLASS cl_stab_dblog_utility DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS retrieve_logs
      IMPORTING
        it_objects           TYPE tr_tabnames
        it_user_names        TYPE spers_ulst OPTIONAL
        iv_start_date        TYPE d
        iv_start_time        TYPE t
        iv_end_date          TYPE d
        iv_end_time          TYPE t
        iv_tables_only       TYPE abap_bool OPTIONAL
        iv_read_archive_data TYPE abap_bool OPTIONAL
        iv_alv_output        TYPE abap_bool OPTIONAL
      EXPORTING
        eo_outtab            TYPE REF TO data
      RAISING
        cx_stab_logging_not_enabled
        cx_stab_dblog_utility.

    CLASS-METHODS get_log_line_type
      IMPORTING
        iv_table_name  TYPE tabname
      RETURNING
        VALUE(ro_type) TYPE REF TO cl_abap_structdescr
      RAISING
        cx_stab_dblog_utility.

    CLASS-METHODS get_record_line_type
      IMPORTING
        iv_table_name  TYPE tabname
      RETURNING
        VALUE(ro_type) TYPE REF TO cl_abap_structdescr
      RAISING
        cx_stab_dblog_utility.

    CLASS-METHODS get_current_image
      IMPORTING
        iv_table_name  TYPE tabname
        iv_logkey      TYPE string
      RETURNING
        VALUE(ro_data) TYPE REF TO data
      RAISING
        cx_stab_dblog_utility.

    CLASS-METHODS decode_logdata
      IMPORTING
        iv_table_name  TYPE tabname
        iv_logdata     TYPE xsequence
        iv_dataln      TYPE i
      RETURNING
        VALUE(ro_data) TYPE REF TO data
      RAISING
        cx_stab_dblog_utility.

    CLASS-METHODS append_log_copy
      IMPORTING
        is_log        TYPE dbtablog
        iv_type       TYPE c
        ir_data       TYPE REF TO data
        io_line_descr TYPE REF TO cl_abap_structdescr
      CHANGING
        ct_output     TYPE ANY TABLE.
  PRIVATE SECTION.
    CLASS-METHODS append_text_component
      IMPORTING
        iv_name       TYPE string
        iv_length     TYPE i
      CHANGING
        ct_components TYPE cl_abap_structdescr=>component_table.
ENDCLASS.

CLASS cl_stab_dblog_utility IMPLEMENTATION.
  METHOD append_text_component.
    DATA ls_component TYPE cl_abap_structdescr=>component.

    ls_component-name = iv_name.
    ls_component-type = cl_abap_elemdescr=>get_c( iv_length ).
    APPEND ls_component TO ct_components.
  ENDMETHOD.

  METHOD get_log_line_type.
    DATA lo_table_type TYPE REF TO cl_abap_typedescr.
    DATA lo_source_type TYPE REF TO cl_abap_structdescr.
    DATA lt_components TYPE cl_abap_structdescr=>component_table.
    DATA ls_component TYPE cl_abap_structdescr=>component.
    DATA lo_record_type TYPE REF TO cl_abap_structdescr.

    lo_table_type = cl_abap_typedescr=>describe_by_name( p_name = iv_table_name ).
    IF lo_table_type IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_stab_dblog_utility
        EXPORTING text = |Unknown table { iv_table_name }|.
    ENDIF.

    TRY.
        lo_source_type ?= lo_table_type.
      CATCH cx_sy_move_cast_error.
        RAISE EXCEPTION TYPE cx_stab_dblog_utility
          EXPORTING text = |{ iv_table_name } is not a table structure|.
    ENDTRY.

    APPEND VALUE #( name = 'TLOG_LOGDATE' type = cl_abap_elemdescr=>get_d( ) ) TO lt_components.
    APPEND VALUE #( name = 'TLOG_LOGTIME' type = cl_abap_elemdescr=>get_t( ) ) TO lt_components.
    append_text_component( EXPORTING iv_name = 'LOGID' iv_length = 18 CHANGING ct_components = lt_components ).
    append_text_component( EXPORTING iv_name = 'TLOG_OPTYPE' iv_length = 1 CHANGING ct_components = lt_components ).
    append_text_component( EXPORTING iv_name = 'TLOG_USERNAME' iv_length = 12 CHANGING ct_components = lt_components ).
    append_text_component( EXPORTING iv_name = 'TCODE' iv_length = 20 CHANGING ct_components = lt_components ).
    append_text_component( EXPORTING iv_name = 'PROGNAME' iv_length = 40 CHANGING ct_components = lt_components ).

    lo_record_type = get_record_line_type( iv_table_name ).
    LOOP AT lo_record_type->get_components( ) INTO ls_component.
      APPEND ls_component TO lt_components.
    ENDLOOP.
    ro_type = cl_abap_structdescr=>create( p_components = lt_components ).
  ENDMETHOD.

  METHOD get_record_line_type.
    DATA lo_source_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_source_struct TYPE REF TO cl_abap_structdescr.
    DATA lt_source_components TYPE cl_abap_structdescr=>component_table.
    DATA lt_record_components TYPE cl_abap_structdescr=>component_table.
    DATA ls_component TYPE cl_abap_structdescr=>component.

    lo_source_descr = cl_abap_typedescr=>describe_by_name( p_name = iv_table_name ).
    IF lo_source_descr IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_stab_dblog_utility
        EXPORTING text = |Unknown table { iv_table_name }|.
    ENDIF.
    TRY.
        lo_source_struct ?= lo_source_descr.
      CATCH cx_sy_move_cast_error.
        RAISE EXCEPTION TYPE cx_stab_dblog_utility
          EXPORTING text = |{ iv_table_name } is not a table structure|.
    ENDTRY.
    lt_source_components = lo_source_struct->get_components( ).
    LOOP AT lt_source_components INTO ls_component WHERE name <> 'MANDT'.
      APPEND ls_component TO lt_record_components.
    ENDLOOP.
    ro_type = cl_abap_structdescr=>create( p_components = lt_record_components ).
  ENDMETHOD.

  METHOD get_current_image.
    DATA lo_source_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_source_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_record_descr TYPE REF TO cl_abap_structdescr.
    DATA lo_table_descr TYPE REF TO cl_abap_tabledescr.
    DATA lt_fields TYPE ddfields.
    DATA lt_select_fields TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA lt_source_components TYPE cl_abap_structdescr=>component_table.
    DATA ls_field TYPE dfies.
    DATA ls_component TYPE cl_abap_structdescr=>component.
    DATA lv_where TYPE string.
    DATA lv_key_value TYPE string.
    DATA lv_key_offset TYPE i.
    DATA lv_key_length TYPE i.
    DATA lv_quote TYPE c LENGTH 1 VALUE ''''.
    DATA lr_table TYPE REF TO data.
    FIELD-SYMBOLS <lt_current> TYPE ANY TABLE.
    FIELD-SYMBOLS <ls_current> TYPE any.
    FIELD-SYMBOLS <ls_result> TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.

    lo_source_descr = cl_abap_typedescr=>describe_by_name( p_name = iv_table_name ).
    IF lo_source_descr IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_stab_dblog_utility
        EXPORTING text = |Unknown table { iv_table_name }|.
    ENDIF.
    TRY.
        lo_source_struct ?= lo_source_descr.
      CATCH cx_sy_move_cast_error.
        RAISE EXCEPTION TYPE cx_stab_dblog_utility
          EXPORTING text = |{ iv_table_name } is not a table structure|.
    ENDTRY.

    lt_fields = lo_source_struct->get_ddic_field_list( ).
    LOOP AT lt_fields INTO ls_field WHERE keyflag = abap_true.
      IF lv_where IS NOT INITIAL.
        lv_where = lv_where && ' AND '.
      ENDIF.
      lv_key_length = ls_field-leng.
      lv_key_value = iv_logkey+lv_key_offset(lv_key_length).
      REPLACE ALL OCCURRENCES OF lv_quote IN lv_key_value WITH |{ lv_quote }{ lv_quote }|.
      lv_where = lv_where && |{ ls_field-fieldname } = '{ lv_key_value }'|.
      lv_key_offset = lv_key_offset + lv_key_length.
    ENDLOOP.

    lo_table_descr = cl_abap_tabledescr=>create(
      p_line_type = lo_source_struct
      p_table_kind = cl_abap_tabledescr=>tablekind_std
      p_key_kind = cl_abap_tabledescr=>keydefkind_empty ).
    CREATE DATA lr_table TYPE HANDLE lo_table_descr.
    ASSIGN lr_table->* TO <lt_current>.
    lt_source_components = lo_source_struct->get_components( ).
    LOOP AT lt_source_components INTO ls_component.
      APPEND ls_component-name TO lt_select_fields.
    ENDLOOP.
    SELECT (lt_select_fields) FROM (iv_table_name)
      INTO TABLE @<lt_current>
      WHERE (lv_where)
      ORDER BY PRIMARY KEY.

    lo_record_descr = get_record_line_type( iv_table_name ).
    CREATE DATA ro_data TYPE HANDLE lo_record_descr.
    ASSIGN ro_data->* TO <ls_result>.
    LOOP AT <lt_current> ASSIGNING <ls_current>.
      LOOP AT lo_record_descr->get_components( ) INTO ls_component.
        ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_current> TO <lv_value>.
        ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_result> TO FIELD-SYMBOL(<lv_target>).
        <lv_target> = <lv_value>.
      ENDLOOP.
      EXIT.
    ENDLOOP.
  ENDMETHOD.

  METHOD decode_logdata.
    DATA lo_source_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_source_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_decoded_descr TYPE REF TO cl_abap_structdescr.
    DATA lt_source_components TYPE cl_abap_structdescr=>component_table.
    DATA ls_component TYPE cl_abap_structdescr=>component.
    DATA lv_kind TYPE abap_typekind.
    DATA lv_offset TYPE i.
    DATA lv_bytes TYPE i.
    DATA lv_align TYPE i.
    DATA lv_decimals TYPE i.
    DATA lv_value TYPE string.
    DATA lv_raw TYPE xstring.
    FIELD-SYMBOLS <ls_decoded> TYPE any.
    FIELD-SYMBOLS <lv_field> TYPE any.

    lo_source_descr = cl_abap_typedescr=>describe_by_name( p_name = iv_table_name ).
    IF lo_source_descr IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_stab_dblog_utility
        EXPORTING text = |Unknown table { iv_table_name }|.
    ENDIF.
    TRY.
        lo_source_struct ?= lo_source_descr.
      CATCH cx_sy_move_cast_error.
        RAISE EXCEPTION TYPE cx_stab_dblog_utility
          EXPORTING text = |{ iv_table_name } is not a table structure|.
    ENDTRY.

    lo_decoded_descr = get_record_line_type( iv_table_name ).
    lt_source_components = lo_source_struct->get_components( ).
    CREATE DATA ro_data TYPE HANDLE lo_decoded_descr.
    ASSIGN ro_data->* TO <ls_decoded>.

    lv_offset = 0.
    WRITE '@KERNEL const logBuffer = Buffer.from(iv_logdata.get(), "hex");'.
    LOOP AT lt_source_components INTO ls_component.
      IF ls_component-name <> 'MANDT'.
        ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_decoded> TO <lv_field>.
      ENDIF.
      lo_descr = ls_component-type.
      lv_kind = lo_descr->type_kind.
      lv_decimals = lo_descr->decimals.
      lv_bytes = lo_descr->length.
      lv_align = 1.

      CASE lv_kind.
        WHEN cl_abap_typedescr=>typekind_char OR cl_abap_typedescr=>typekind_num
              OR cl_abap_typedescr=>typekind_date OR cl_abap_typedescr=>typekind_time.
          lv_align = 2.
        WHEN cl_abap_typedescr=>typekind_int1 OR cl_abap_typedescr=>typekind_int2
              OR cl_abap_typedescr=>typekind_int.
          lv_align = 4.
          lv_bytes = 4.
        WHEN cl_abap_typedescr=>typekind_int8 OR cl_abap_typedescr=>typekind_float.
          lv_align = 8.
          lv_bytes = 8.
        WHEN cl_abap_typedescr=>typekind_packed.
          lv_align = 1.
        WHEN cl_abap_typedescr=>typekind_hex.
          lv_align = 1.
        WHEN cl_abap_typedescr=>typekind_string OR cl_abap_typedescr=>typekind_xstring.
          lv_align = 1.
        WHEN OTHERS.
          RAISE EXCEPTION TYPE cx_stab_dblog_utility
            EXPORTING text = |Unsupported LOGDATA type in { iv_table_name }-{ ls_component-name }|.
      ENDCASE.

      IF lv_align > 1.
        lv_offset = ( ( lv_offset + lv_align - 1 ) DIV lv_align ) * lv_align.
      ENDIF.
      CLEAR lv_value.
      CLEAR lv_raw.

      CASE lv_kind.
        WHEN cl_abap_typedescr=>typekind_char OR cl_abap_typedescr=>typekind_num
              OR cl_abap_typedescr=>typekind_date OR cl_abap_typedescr=>typekind_time.
          WRITE '@KERNEL lv_value.set(logBuffer.subarray(lv_offset.get(), lv_offset.get() + lv_bytes.get()).toString("utf16le"));'.
        WHEN cl_abap_typedescr=>typekind_int1 OR cl_abap_typedescr=>typekind_int2
              OR cl_abap_typedescr=>typekind_int.
          WRITE '@KERNEL if (logBuffer.length >= lv_offset.get() + 4) { lv_value.set(String(logBuffer.readInt32LE(lv_offset.get()))); }'.
        WHEN cl_abap_typedescr=>typekind_int8.
          WRITE '@KERNEL if (logBuffer.length >= lv_offset.get() + 8) { lv_value.set(logBuffer.readBigInt64LE(lv_offset.get()).toString()); }'.
        WHEN cl_abap_typedescr=>typekind_float.
          WRITE '@KERNEL if (logBuffer.length >= lv_offset.get() + 8) { lv_value.set(String(logBuffer.readDoubleLE(lv_offset.get()))); }'.
        WHEN cl_abap_typedescr=>typekind_packed.
          WRITE '@KERNEL if (logBuffer.length >= lv_offset.get() + lv_bytes.get()) {'.
          WRITE '@KERNEL   const packedHex = logBuffer.subarray(lv_offset.get(), lv_offset.get() + lv_bytes.get()).toString("hex");'.
          WRITE '@KERNEL   const nibbleDigits = packedHex.slice(0, -1).split("").map((n) => parseInt(n, 16)).join("");'.
          WRITE '@KERNEL   const packedSign = parseInt(packedHex.slice(-1), 16);'.
          WRITE '@KERNEL   const whole = nibbleDigits.length - lv_decimals.get();'.
          WRITE '@KERNEL   let packedText = nibbleDigits;'.
          WRITE '@KERNEL   if (lv_decimals.get() > 0) { packedText = nibbleDigits.slice(0, whole) + "." + nibbleDigits.slice(whole); }'.
          WRITE '@KERNEL   if (packedSign === 13) { packedText = "-" + packedText; }'.
          WRITE '@KERNEL   lv_value.set(packedText);'.
          WRITE '@KERNEL }'.
        WHEN cl_abap_typedescr=>typekind_hex.
          WRITE '@KERNEL lv_raw.set(logBuffer.subarray(lv_offset.get(), lv_offset.get() + lv_bytes.get()).toString("hex").toUpperCase());'.
        WHEN cl_abap_typedescr=>typekind_string.
          WRITE '@KERNEL const end = Math.min(logBuffer.length, iv_dataln.get());'.
          WRITE '@KERNEL lv_value.set(logBuffer.subarray(lv_offset.get(), end).toString("utf16le").replace(/\u0000+$/u, ""));'.
        WHEN cl_abap_typedescr=>typekind_xstring.
          WRITE '@KERNEL const end = Math.min(logBuffer.length, iv_dataln.get());'.
          WRITE '@KERNEL lv_raw.set(logBuffer.subarray(lv_offset.get(), end).toString("hex").toUpperCase());'.
      ENDCASE.

      IF ls_component-name <> 'MANDT'.
        IF lv_kind = cl_abap_typedescr=>typekind_hex OR lv_kind = cl_abap_typedescr=>typekind_xstring.
          <lv_field> = lv_raw.
        ELSE.
          <lv_field> = lv_value.
        ENDIF.
      ENDIF.
      lv_offset = lv_offset + lv_bytes.
    ENDLOOP.
  ENDMETHOD.

  METHOD append_log_copy.
    DATA lo_data_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_data_struct TYPE REF TO cl_abap_structdescr.
    DATA lt_components TYPE cl_abap_structdescr=>component_table.
    DATA ls_component TYPE cl_abap_structdescr=>component.
    FIELD-SYMBOLS <ls_output> TYPE any.
    FIELD-SYMBOLS <ls_data> TYPE any.
    FIELD-SYMBOLS <lv_output> TYPE any.
    FIELD-SYMBOLS <lv_data> TYPE any.

    INSERT INITIAL LINE INTO TABLE ct_output ASSIGNING <ls_output>.
    ASSIGN COMPONENT 'TLOG_LOGDATE' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = is_log-logdate.
    ASSIGN COMPONENT 'TLOG_LOGTIME' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = is_log-logtime.
    ASSIGN COMPONENT 'LOGID' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = is_log-logid.
    ASSIGN COMPONENT 'TLOG_OPTYPE' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = iv_type.
    ASSIGN COMPONENT 'TLOG_USERNAME' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = is_log-username.
    ASSIGN COMPONENT 'TCODE' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = is_log-tcode.
    ASSIGN COMPONENT 'PROGNAME' OF STRUCTURE <ls_output> TO <lv_output>.
    <lv_output> = is_log-progname.

    ASSIGN ir_data->* TO <ls_data>.
    lo_data_descr = cl_abap_typedescr=>describe_by_data_ref( ir_data ).
    lo_data_struct ?= lo_data_descr.
    lt_components = lo_data_struct->get_components( ).
    LOOP AT lt_components INTO ls_component.
      ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_data> TO <lv_data>.
      ASSIGN COMPONENT ls_component-name OF STRUCTURE <ls_output> TO <lv_output>.
      <lv_output> = <lv_data>.
    ENDLOOP.
  ENDMETHOD.

  METHOD retrieve_logs.
    DATA lv_table_name TYPE tabname.
    DATA lv_start_stamp TYPE string.
    DATA lv_end_stamp TYPE string.
    DATA lv_logging TYPE abap_bool.
    DATA lv_table_exists TYPE abap_bool.
    DATA lt_tabname_range TYPE RANGE OF tabname.
    DATA ls_tabname_range LIKE LINE OF lt_tabname_range.
    DATA lt_all_logs TYPE STANDARD TABLE OF dbtablog WITH EMPTY KEY.
    DATA lt_components TYPE cl_abap_structdescr=>component_table.
    DATA lt_table_components TYPE cl_abap_structdescr=>component_table.
    DATA lo_line_descr TYPE REF TO cl_abap_structdescr.
    DATA lo_table_descr TYPE REF TO cl_abap_tabledescr.
    DATA lo_source_descr TYPE REF TO cl_abap_typedescr.
    DATA lo_source_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_data TYPE REF TO data.
    DATA lo_after_data TYPE REF TO data.
    DATA ls_log TYPE dbtablog.
    DATA ls_next TYPE dbtablog.
    DATA ls_component TYPE cl_abap_structdescr=>component.
    DATA lv_next_found TYPE abap_bool.
    DATA lv_user_found TYPE abap_bool.
    DATA lv_stamp TYPE string.
    FIELD-SYMBOLS <lt_output> TYPE ANY TABLE.

    lv_start_stamp = |{ iv_start_date }{ iv_start_time }|.
    lv_end_stamp = |{ iv_end_date }{ iv_end_time }|.
    IF lv_start_stamp > lv_end_stamp.
      RAISE EXCEPTION TYPE cx_stab_dblog_utility
        EXPORTING text = 'Start date and time must not be after end date and time'.
    ENDIF.

    LOOP AT it_objects INTO lv_table_name.
      ls_tabname_range-sign = 'I'.
      ls_tabname_range-option = 'EQ'.
      ls_tabname_range-low = lv_table_name.
      APPEND ls_tabname_range TO lt_tabname_range.
      CLEAR lv_logging.
      CLEAR lv_table_exists.
      WRITE '@KERNEL const tableInfo = abap.DDIC[lv_table_name.get().toUpperCase().trimEnd()]; lv_table_exists.set(tableInfo ? "X" : ""); lv_logging.set(tableInfo?.changeLogging ? "X" : "");'.
      IF lv_table_exists <> abap_true.
        RAISE EXCEPTION TYPE cx_stab_dblog_utility
          EXPORTING text = |Unknown table { lv_table_name }|.
      ENDIF.
      IF lv_logging <> abap_true.
        RAISE EXCEPTION TYPE cx_stab_logging_not_enabled
          EXPORTING text = |Change logging is not enabled for { lv_table_name }|.
      ENDIF.
      IF lo_line_descr IS NOT BOUND.
        lo_line_descr = get_log_line_type( lv_table_name ).
        lt_components = lo_line_descr->get_components( ).
      ELSE.
        lo_source_descr = cl_abap_typedescr=>describe_by_name( p_name = lv_table_name ).
        lo_source_struct ?= lo_source_descr.
        lt_table_components = lo_source_struct->get_components( ).
        LOOP AT lt_table_components INTO ls_component WHERE name <> 'MANDT'.
          READ TABLE lt_components WITH KEY name = ls_component-name TRANSPORTING NO FIELDS.
          IF sy-subrc <> 0.
            APPEND ls_component TO lt_components.
          ENDIF.
        ENDLOOP.
      ENDIF.
    ENDLOOP.
    IF lt_tabname_range IS INITIAL.
      RAISE EXCEPTION TYPE cx_stab_dblog_utility
        EXPORTING text = 'At least one table name is required'.
    ENDIF.
    lo_line_descr = cl_abap_structdescr=>create( p_components = lt_components ).
    SELECT logdate, logtime, logid, tabname, logkey, hostname, username, tcode, progname,
           optype, versno, language, dataln, logdata
      FROM dbtablog
      INTO TABLE @lt_all_logs
      WHERE tabname IN @lt_tabname_range
      ORDER BY logdate, logtime, logid.
    SORT lt_all_logs BY logdate logtime logid.
    lo_table_descr = cl_abap_tabledescr=>create(
      p_line_type = lo_line_descr
      p_table_kind = cl_abap_tabledescr=>tablekind_std
      p_key_kind = cl_abap_tabledescr=>keydefkind_empty ).
    CREATE DATA eo_outtab TYPE HANDLE lo_table_descr.
    ASSIGN eo_outtab->* TO <lt_output>.

    LOOP AT lt_all_logs INTO ls_log.
      IF ls_log-logdate < iv_start_date OR ls_log-logdate > iv_end_date
          OR ( ls_log-logdate = iv_start_date AND ls_log-logtime < iv_start_time )
          OR ( ls_log-logdate = iv_end_date AND ls_log-logtime > iv_end_time ).
        CONTINUE.
      ENDIF.
      lv_user_found = abap_true.
      IF it_user_names IS NOT INITIAL.
        lv_user_found = abap_false.
        READ TABLE it_user_names WITH TABLE KEY table_line = ls_log-username TRANSPORTING NO FIELDS.
        IF sy-subrc = 0.
          lv_user_found = abap_true.
        ENDIF.
      ENDIF.
      IF lv_user_found = abap_false.
        CONTINUE.
      ENDIF.

      lo_data = decode_logdata(
        iv_table_name = ls_log-tabname
        iv_logdata = ls_log-logdata
        iv_dataln = ls_log-dataln ).
      IF ls_log-optype = 'U'.
        append_log_copy(
          EXPORTING
            is_log = ls_log
            iv_type = 'O'
            ir_data = lo_data
            io_line_descr = lo_line_descr
          CHANGING
            ct_output = <lt_output> ).

        CLEAR lv_next_found.
        LOOP AT lt_all_logs INTO ls_next WHERE tabname = ls_log-tabname AND logkey = ls_log-logkey.
          lv_stamp = |{ ls_next-logdate }{ ls_next-logtime }{ ls_next-logid }|.
          IF lv_stamp > |{ ls_log-logdate }{ ls_log-logtime }{ ls_log-logid }|.
            lv_next_found = abap_true.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_next_found = abap_true.
          lo_after_data = decode_logdata(
            iv_table_name = ls_next-tabname
            iv_logdata = ls_next-logdata
            iv_dataln = ls_next-dataln ).
        ELSE.
          lo_after_data = get_current_image(
            iv_table_name = ls_log-tabname
            iv_logkey     = CONV string( ls_log-logkey ) ).
        ENDIF.
        append_log_copy(
          EXPORTING
            is_log = ls_log
            iv_type = 'N'
            ir_data = lo_after_data
            io_line_descr = lo_line_descr
          CHANGING
            ct_output = <lt_output> ).
      ELSE.
        append_log_copy(
          EXPORTING
            is_log = ls_log
            iv_type = ls_log-optype
            ir_data = lo_data
            io_line_descr = lo_line_descr
          CHANGING
            ct_output = <lt_output> ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
