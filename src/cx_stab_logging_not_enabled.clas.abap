CLASS cx_stab_logging_not_enabled DEFINITION PUBLIC INHERITING FROM cx_static_check.
  PUBLIC SECTION.
    METHODS constructor
      IMPORTING
        text TYPE string.
    METHODS if_message~get_text REDEFINITION.
  PRIVATE SECTION.
    DATA mv_text TYPE string.
ENDCLASS.

CLASS cx_stab_logging_not_enabled IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    mv_text = text.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = mv_text.
  ENDMETHOD.
ENDCLASS.
