# ABAP Coding Guidelines & Best Practices

This document establishes the official development standards, performance optimization rules, and quality assurance workflows for custom ABAP development. All new objects, enhancements, and refactored legacy code must conform to these principles.

---

## 1. Process-Driven Customizing via Dynamic Variables

To avoid hardcoding constants within source code for process-relevant customizing, dynamic repository tables must be utilized. 

### Guidelines
* Before introducing a new configuration rule or user exit variable, always verify if an entry for a similar process or requirement already exists. Use a new entry only if nothing matching is found.
* Group and organize user exits or configuration identifiers numerically using predefined developer ranges allocated to development partners or internal teams.
* Ensure that table links correctly connect user exit numbers to the precise source code components, selection parameters (`Selfields`), and variable value results (`Varfields`).

---

## 2. Naming Standards & Code Readability

Clear, self-describing code ensures that developers can easily maintain and enhance software components over time.

### Variable Declarations
* **Rule:** Variable names must explicitly state the context or database field description whose data they contain. Avoid generic names like `L_VALUE` or `TEMP1`.
* **Prefixing:** Adhere to technical scopes: `lv_` for local variables, `ls_` or `lwa_` for local structures/work areas, `lt_` for local tables, `gv_` for global variables, `gt_` for global tables, and `lr_` or `lo_` for local reference variables/objects.

#### Do
```abap
SELECT matnr, maktx
  FROM makt
  INTO TABLE lt_mat_desc
  WHERE matnr IN s_matnr.

READ TABLE lt_mat_desc INTO lw_table WITH KEY matnr = lv_matnr.
IF sy-subrc = 0.
  lv_mat_desc = lw_table-maktx.
ENDIF.
SELECT matnr, maktx
  FROM makt
  INTO TABLE lt_table
  WHERE matnr IN s_matnr.

READ TABLE lt_table INTO lw_table WITH KEY matnr = lv_matnr.
IF sy-subrc = 0.
  l_value = lw_table-maktx.
ENDIF.
IF lwa_xvbuk-lvstk <> 'A'. " check if lvstk not equal to A
  LOOP AT xlips TRANSPORTING NO FIELDS
    WHERE vbeln = <fs_new_xlikp>-vbeln 
      AND updkz = lc_ins 
      AND uecha <> space.
    
    " set logic value
    lv_logic = lc_bsi.
    EXIT.
  ENDLOOP.
ENDIF.


" If the overall status of WM activities is Not yet processed
IF lwa_xvbuk-lvstk <> 'A'.
  " Check if a batch-split item was created for the order
  LOOP AT xlips TRANSPORTING NO FIELDS
    WHERE vbeln = <fs_new_xlikp>-vbeln 
      AND updkz = lc_ins 
      AND uecha <> space.
    
    " If yes, set the logic to proceed as 'Batch Split Item' (BSI)
    lv_logic = lc_bsi.
    EXIT.
  ENDLOOP.
ENDIF.

ABAP Objects must be used wherever possible for new and further developments. Classic procedural structures (such as standalone function modules or subroutines) should only be created in exceptional cases.  Strategic BenefitsData Encapsulation: Unlike classic procedural programming where application state is determined by volatile global variables, ABAP Objects encapsulates state securely within classes.  Manageable Complexity: Object-oriented architectures handle software complexity via robust, cleansed syntax rules, inheritance, and clean lifecycle management.  Event-Driven Flows: Features publish-and-subscribe mechanisms that loosely couple different applications together. 

CLASS lcl_material_handler DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_plant,
             werks   TYPE werks_d,  " Plant
             adrnr   TYPE adrnr,    " Address
             city1   TYPE ad_city1, " City
             country TYPE land1,    " Country
           END OF ty_plant.

    METHODS: get_data,
             print_document.
ENDCLASS.

CLASS lcl_material_handler IMPLEMENTATION.
  METHOD get_data.
    DATA(lv_delivery_number) = nast-objky.
    
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_delivery_number
      IMPORTING
        output = lv_delivery_number.
        
    gv_delivery_number = lv_delivery_number.
  ENDMETHOD.
  
  METHOD print_document.
    " Dynamic document output logic
  ENDMETHOD.
ENDCLASS.

" Instance creation via functional constructor expression
DATA(lo_handler) = NEW lcl_material_handler( ).
lo_handler->get_data( ).

" Calling methods inside static helper utility environments
lcl_static_utility=>get_data(
  EXPORTING
    iv_parameter1 = lv_parameter1
  IMPORTING
    ev_return     = lv_return
).
