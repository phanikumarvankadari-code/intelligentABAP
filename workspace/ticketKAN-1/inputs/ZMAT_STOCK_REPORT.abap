PROGRAM zmat_stock_report.

*&---------------------------------------------------------------------*
*& Material Stock Report
*& Purpose: Display material stock levels across plants & storage locations
*& Using CDS View (ZI_MAT_STOCK) + ABAP 7.50+ modern syntax
*&---------------------------------------------------------------------*

CONSTANTS gc_message_class TYPE sxco_msg_id VALUE 'ZMC_STOCK_RPT'.

TYPES: BEGIN OF ts_filter,
         matnr_from TYPE mara-matnr,
         matnr_to   TYPE mara-matnr,
         werks      TYPE marc-werks,
         lgort      TYPE mard-lgort,
         min_qty    TYPE mard-labst,
       END OF ts_filter.

*---SELECTION SCREEN---
SELECTION-SCREEN BEGIN OF BLOCK blk_input WITH FRAME TITLE INPUT_BLOCK.

PARAMETERS:
  p_matnr_f TYPE mara-matnr OBLIGATORY
  LABEL AS TEXT-001,
  p_matnr_t TYPE mara-matnr
  LABEL AS TEXT-002,
  p_plant TYPE marc-werks OBLIGATORY
  LABEL AS TEXT-003,
  p_lgort TYPE mard-lgort
  LABEL AS TEXT-004,
  p_min_qty TYPE mard-labst DEFAULT 0
  LABEL AS TEXT-005.

SELECTION-SCREEN END OF BLOCK blk_input.

*---START-OF-SELECTION---
START-OF-SELECTION.
  DATA: lt_stock_data TYPE zcl_mat_stock=>tt_stock_data,
        lv_msg        TYPE string,
        lv_is_valid   TYPE abap_bool.

  DATA(lo_stock) = NEW zcl_mat_stock( ).

  * Validate inputs
  lo_stock->validate_inputs(
    EXPORTING
      iv_matnr_from = p_matnr_f
      iv_matnr_to   = p_matnr_t
      iv_plant      = p_plant
    IMPORTING
      ev_is_valid   = lv_is_valid
      ev_msg        = lv_msg
  ).

  IF lv_is_valid = abap_false.
    MESSAGE lv_msg TYPE 'E'.
    RETURN.
  ENDIF.

  * Fetch stock data
  lo_stock->fetch_stock_data(
    EXPORTING
      iv_matnr_from = p_matnr_f
      iv_matnr_to   = p_matnr_t
      iv_plant      = p_plant
      iv_lgort      = p_lgort
      iv_min_qty    = p_min_qty
    IMPORTING
      et_stock_data = lt_stock_data
      ev_msg        = lv_msg
  ).

  * Show message (INFO or ERROR)
  IF lv_msg IS NOT INITIAL.
    IF lv_msg(5) = 'ERROR'.
      MESSAGE lv_msg TYPE 'E'.
    ELSE.
      MESSAGE lv_msg TYPE 'I'.
    ENDIF.
  ENDIF.

  * Display ALV report
  IF lt_stock_data IS NOT INITIAL.
    lo_stock->display_alv( IMPORTING it_stock_data = lt_stock_data ).
  ELSE.
    MESSAGE 'No data to display.' TYPE 'W'.
  ENDIF.
