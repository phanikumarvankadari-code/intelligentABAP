CLASS zcl_mat_stock DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_stock_data,
             matnr      TYPE mara-matnr,
             mtart      TYPE mara-mtart,
             meins      TYPE mara-meins,
             maktx      TYPE makt-maktx,
             werks      TYPE marc-werks,
             lgort      TYPE mard-lgort,
             labst      TYPE mard-labst,
             umlmc      TYPE mard-umlmc,
             einme      TYPE mard-einme,
             stock_value TYPE dec15_2,
             aedat      TYPE mard-aedat,
             aendu      TYPE mard-aendu,
           END OF ts_stock_data.

    TYPES: tt_stock_data TYPE STANDARD TABLE OF ts_stock_data WITH EMPTY KEY.

    METHODS: fetch_stock_data
      IMPORTING
        iv_matnr_from TYPE mara-matnr
        iv_matnr_to   TYPE mara-matnr
        iv_plant      TYPE marc-werks
        iv_lgort      TYPE mard-lgort OPTIONAL
        iv_min_qty    TYPE mard-labst DEFAULT 0
      EXPORTING
        et_stock_data TYPE tt_stock_data
        ev_msg        TYPE string,

      validate_inputs
        IMPORTING
          iv_matnr_from TYPE mara-matnr
          iv_matnr_to   TYPE mara-matnr
          iv_plant      TYPE marc-werks
        EXPORTING
          ev_is_valid   TYPE abap_bool
          ev_msg        TYPE string,

      display_alv
        IMPORTING
          it_stock_data TYPE tt_stock_data,

      enrich_with_descriptions
        CHANGING
          ct_stock_data TYPE tt_stock_data.

  PRIVATE SECTION.
    DATA: mo_alv_table TYPE REF TO cl_salv_table.
ENDCLASS.

CLASS zcl_mat_stock IMPLEMENTATION.
  METHOD fetch_stock_data.
    ev_msg = 'Fetching stock data...'.

    IF iv_matnr_from IS INITIAL OR iv_plant IS INITIAL.
      ev_msg = 'ERROR: Material and Plant are mandatory.'.
      RETURN.
    ENDIF.

    TRY.
      SELECT
        matnr, mtart, meins, maktx, werks, lgort,
        labst, umlmc, einme, stock_value, aedat, aendu
        INTO TABLE @et_stock_data
        FROM zi_mat_stock
        WHERE matnr >= @iv_matnr_from
          AND matnr <= @iv_matnr_to
          AND werks = @iv_plant
          AND labst >= @iv_min_qty.

      IF sy-subrc = 0.
        ev_msg = |Success: { lines( et_stock_data ) } records fetched.|.
        CALL METHOD me->enrich_with_descriptions( CHANGING ct_stock_data = et_stock_data ).
      ELSE.
        ev_msg = 'INFO: No stock records found for the selected criteria.'.
      ENDIF.

    CATCH cx_root INTO DATA(lx_error).
      ev_msg = |ERROR: { lx_error->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.

  METHOD validate_inputs.
    ev_is_valid = abap_true.
    ev_msg = ''.

    IF iv_matnr_from IS INITIAL.
      ev_is_valid = abap_false.
      ev_msg = 'Material FROM is mandatory.'.
      RETURN.
    ENDIF.

    IF iv_plant IS INITIAL.
      ev_is_valid = abap_false.
      ev_msg = 'Plant is mandatory.'.
      RETURN.
    ENDIF.

    IF iv_matnr_to IS NOT INITIAL AND iv_matnr_from > iv_matnr_to.
      ev_is_valid = abap_false.
      ev_msg = 'Material FROM must be <= Material TO.'.
      RETURN.
    ENDIF.
  ENDMETHOD.

  METHOD enrich_with_descriptions.
    " Optional: Add additional descriptions or transformations
    " Currently, CDS view provides all necessary fields
  ENDMETHOD.

  METHOD display_alv.
    TRY.
      cl_salv_table=>factory(
        IMPORTING
          r_salv_table = mo_alv_table
        CHANGING
          t_table = it_stock_data
      ).

      " Configure ALV display
      DATA(lo_columns) = mo_alv_table->get_columns( ).
      lo_columns->set_optimize( abap_true ).

      " Display the ALV table
      mo_alv_table->display( ).

    CATCH cx_salv_msg INTO DATA(lx_salv_error).
      MESSAGE lx_salv_error->show( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
