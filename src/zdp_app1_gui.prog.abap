* APP1 frontend - selection screen, Dynpro 0100 and editable ALV grid.
* All business logic is delegated to ZCL_DP_SO_APP=>EXECUTE.
REPORT zdp_app1_gui.

TYPE-POOLS: icon, vrm.
TABLES sscrfields.


  TYPES: BEGIN OF ty_member_version,
           row_number TYPE string,
           data_version TYPE i,
         END OF ty_member_version,
         tt_member_versions TYPE STANDARD TABLE OF ty_member_version WITH EMPTY KEY.

TYPES:
    BEGIN OF ty_edit_row,
      row_number       TYPE string,
      data_version     TYPE i,
      external_order_id TYPE string,
      customer         TYPE string,
      material         TYPE string,
      quantity         TYPE string,
      requested_date   TYPE string,
      plant            TYPE string,
      unit             TYPE string,
    END OF ty_edit_row,
    tt_edit_rows TYPE STANDARD TABLE OF ty_edit_row WITH EMPTY KEY,
    BEGIN OF ty_update,
      batch_id TYPE string,
      rows     TYPE tt_edit_rows,
    END OF ty_update.


TYPES: BEGIN OF ty_api_row,
         row_number TYPE string,
         external_order_id TYPE string,
         customer TYPE string,
         material TYPE string,
         quantity TYPE string,
         unit TYPE string,
         requested_date TYPE string,
         plant TYPE string,
         status TYPE string,
         sales_order TYPE string,
         item_number TYPE string,
         message TYPE string,
         messages TYPE zdpso_msg_tt,
         so_quantity TYPE string,
         confirmed_qty TYPE string,
         unconfirmed_qty TYPE string,
         atp_unit TYPE string,
         delivery_plan TYPE string,
         atp_status TYPE string,
         atp_date TYPE string,
         initial_conf_date TYPE string,
         initial_conf_qty TYPE string,
         draft_available TYPE abap_bool,
         can_edit TYPE abap_bool,
         data_version TYPE i,
         edit_note TYPE string,
         raw_ext_id TYPE string,
         raw_customer TYPE string,
         raw_material TYPE string,
         raw_qty TYPE string,
         raw_req_date TYPE string,
         raw_plant TYPE string,
         raw_unit TYPE string,
       END OF ty_api_row,
       tt_api_rows TYPE STANDARD TABLE OF ty_api_row WITH EMPTY KEY,
       BEGIN OF ty_response,
         batch_id TYPE string,
         rows TYPE tt_api_rows,
       END OF ty_response,
       BEGIN OF ty_upload,
         file_name      TYPE string,
         content_base64 TYPE string,
         allow_partial  TYPE abap_bool,
         END OF ty_upload,
       BEGIN OF ty_selection,
         batch_id TYPE string,
         row_number TYPE string,
         data_version TYPE i,
         members TYPE tt_member_versions,
       END OF ty_selection,
       BEGIN OF ty_alv,
         batch_id TYPE zdpso_batch-batch_id,
         row_number TYPE zdpso_row-row_number,
          external_order_id TYPE c LENGTH 255,
          customer TYPE c LENGTH 255,
          material TYPE c LENGTH 255,
          quantity TYPE c LENGTH 255,
          unit TYPE c LENGTH 255,
          requested_date TYPE c LENGTH 255,
          plant TYPE c LENGTH 255,
         "Hidden: backend-normalized YYYY-MM-DD, used only for creation priority.
         req_date_iso TYPE c LENGTH 10,
         status TYPE zdpso_row-status,
         status_text TYPE c LENGTH 32,
         light TYPE c LENGTH 1,
         action TYPE c LENGTH 20,
         confirmed_date TYPE c LENGTH 80,
         initial_conf_date TYPE c LENGTH 10,
         initial_conf_qty TYPE c LENGTH 30,
         simulation_error TYPE c LENGTH 255,
         status_icon TYPE icon_d,
         sales_order TYPE zdpso_row-sales_order,
         item_number TYPE zdpso_row-item_number,
         message TYPE zdpso_row-message,
         so_quantity TYPE c LENGTH 30,
         confirmed_qty TYPE c LENGTH 30,
         "UI only: per-date confirmed quantities; keep CONFIRMED_QTY total intact.
         confirmed_qty_display TYPE c LENGTH 120,
         unconfirmed_qty TYPE c LENGTH 30,
         atp_unit TYPE vbap-vrkme,
         atp_status TYPE c LENGTH 1,
         atp_full_date TYPE c LENGTH 10,
         delivery_plan TYPE c LENGTH 1024,
          can_edit TYPE abap_bool,
          data_version TYPE i,
          edit_note TYPE c LENGTH 120,
          cell_styles TYPE lvc_t_styl,
          cell_colors TYPE lvc_t_scol,
       END OF ty_alv,
       tt_alv TYPE STANDARD TABLE OF ty_alv WITH EMPTY KEY,
       tt_row_ids TYPE STANDARD TABLE OF zdpso_row-row_number WITH EMPTY KEY,
       BEGIN OF ty_detail,
         msg_type TYPE bapiret2-type,
         msg_id TYPE bapiret2-id,
         msg_number TYPE bapiret2-number,
         parameter TYPE bapiret2-parameter,
         field TYPE bapiret2-field,
         message TYPE string,
       END OF ty_detail,
       tt_detail TYPE STANDARD TABLE OF ty_detail WITH EMPTY KEY.

DATA gv_okcode TYPE sy-ucomm.
* Filter types follow SAP table fields, preserving conversion exits and lengths.
DATA: gv_h_sales TYPE vbak-vbeln,
      gv_h_date TYPE sy-datum,
      gv_h_ext TYPE zdpso_row-external_order_id.
* Selection-screen COMMENT texts are generated from the declarations below.

SELECTION-SCREEN BEGIN OF BLOCK bsel WITH FRAME TITLE gv_bsel.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 3(18) gv_file FOR FIELD p_file MODIF ID UPL.
    SELECTION-SCREEN POSITION 24.
    PARAMETERS p_file TYPE rlgrap-filename LOWER CASE
      VISIBLE LENGTH 60 MODIF ID UPL.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 3(18) gv_test FOR FIELD p_test MODIF ID UPL.
    SELECTION-SCREEN POSITION 24.
    PARAMETERS p_test AS CHECKBOX MODIF ID UPL.
  SELECTION-SCREEN END OF LINE.

* These selection criteria appear immediately when Display history is chosen.
* Standard SELECT-OPTIONS provide From/To and multiple-selection dialogs.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 3(18) gv_hsol FOR FIELD s_hso MODIF ID HIS.
    SELECTION-SCREEN POSITION 24.
    SELECT-OPTIONS s_hso FOR gv_h_sales MODIF ID HIS.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 3(18) gv_hdat FOR FIELD s_hdat MODIF ID HIS.
    SELECTION-SCREEN POSITION 24.
    SELECT-OPTIONS s_hdat FOR gv_h_date MODIF ID HIS.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 3(18) gv_hext FOR FIELD s_hext MODIF ID HIS.
    SELECTION-SCREEN POSITION 24.
    SELECT-OPTIONS s_hext FOR gv_h_ext MODIF ID HIS.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 3(18) gv_hsts FOR FIELD p_hstat MODIF ID HIS.
    SELECTION-SCREEN POSITION 24.
    PARAMETERS p_hstat TYPE c LENGTH 1 AS LISTBOX
      VISIBLE LENGTH 30 MODIF ID HIS.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK bsel.

SELECTION-SCREEN BEGIN OF BLOCK bmod WITH FRAME TITLE gv_bmod.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_up RADIOBUTTON GROUP act DEFAULT 'X' USER-COMMAND act.
    SELECTION-SCREEN COMMENT 5(65) gv_up.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_hist RADIOBUTTON GROUP act.
    SELECTION-SCREEN COMMENT 5(65) gv_hist.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK bmod.
SELECTION-SCREEN FUNCTION KEY 1.

CLASS lcl_app DEFINITION FINAL.
  PUBLIC SECTION.
    METHODS: start RAISING zcx_dp_so_app,
             preload RAISING zcx_dp_so_app,
             display RAISING zcx_dp_so_app,
              close,
              may_leave RETURNING VALUE(rv_leave) TYPE abap_bool,
             choose_file,
             template RAISING zcx_dp_so_app,
             process_pending RAISING zcx_dp_so_app.
    CLASS-METHODS show_error IMPORTING ix_error TYPE REF TO cx_root.
  PRIVATE SECTION.
    DATA: mo_container TYPE REF TO cl_gui_custom_container,
          mo_grid TYPE REF TO cl_gui_alv_grid,
          mt_rows TYPE tt_alv,
          mt_saved TYPE tt_alv,
          mv_batch TYPE string,
          mv_history TYPE abap_bool,
          mv_from_upload TYPE abap_bool,
          mv_pending_row TYPE i,
          mv_pending_field TYPE lvc_fname,
          mv_test_mode TYPE abap_bool,
          mv_history_readonly TYPE abap_bool,
          mt_pending_create_ids TYPE tt_row_ids,
          mv_auto_save_requested TYPE abap_bool,
          mv_pending_toolbar TYPE sy-ucomm,
          mv_in_save TYPE abap_bool.
    METHODS:
      request IMPORTING iv_operation TYPE string iv_payload TYPE string
        RETURNING VALUE(rs_result) TYPE ty_response RAISING zcx_dp_so_app,
      upload RAISING zcx_dp_so_app,
      load_batch IMPORTING iv_batch TYPE string RAISING zcx_dp_so_app,
      history RAISING zcx_dp_so_app,
      set_result IMPORTING is_result TYPE ty_response,
      refresh RAISING zcx_dp_so_app,
      reatp_history RAISING zcx_dp_so_app,
      apply_styles,
      sync_edits RAISING zcx_dp_so_app,
      has_pending_changes RETURNING VALUE(rv_pending) TYPE abap_bool,
      confirm_discard RETURNING VALUE(rv_discard) TYPE abap_bool,
      save_validate RAISING zcx_dp_so_app,
      import_new_excel RAISING zcx_dp_so_app,
      simulate_ready IMPORTING it_only_rows TYPE tt_row_ids OPTIONAL
        RAISING zcx_dp_so_app,
      on_changed FOR EVENT data_changed OF cl_gui_alv_grid
        IMPORTING er_data_changed,
      on_edit_finished FOR EVENT data_changed_finished OF cl_gui_alv_grid
        IMPORTING e_modified,
      redraw RAISING zcx_dp_so_app,
      fieldcatalog RETURNING VALUE(rt_fcat) TYPE lvc_t_fcat,
      status_text IMPORTING iv_status TYPE zdpso_row-status
        RETURNING VALUE(rv_text) TYPE string,
      selected RETURNING VALUE(rt_rows) TYPE tt_alv,
      select_ready,
      create_after_upload IMPORTING it_only_rows TYPE tt_row_ids OPTIONAL
        RAISING zcx_dp_so_app,
      open_batch RAISING zcx_dp_so_app,
      delete_selected RAISING zcx_dp_so_app,
      details_for_row IMPORTING is_selected TYPE ty_alv
        RAISING zcx_dp_so_app,
      export_csv RAISING zcx_dp_so_app,
      save_binary IMPORTING iv_content TYPE xstring iv_filename TYPE string
        iv_extension TYPE string RAISING zcx_dp_so_app,
      csv_cell IMPORTING iv_text TYPE string
        RETURNING VALUE(rv_text) TYPE string,
      zip_add IMPORTING io_zip TYPE REF TO cl_abap_zip
        iv_name TYPE string iv_xml TYPE string,
      on_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
        IMPORTING e_object e_interactive,
      on_toolbar_command FOR EVENT user_command OF cl_gui_alv_grid
        IMPORTING e_ucomm,
      on_hotspot FOR EVENT hotspot_click OF cl_gui_alv_grid
        IMPORTING e_row_id e_column_id es_row_no.
ENDCLASS.

DATA go_app TYPE REF TO lcl_app.

INITIALIZATION.
  " APP1: Check execute authorization before showing the selection screen.
  AUTHORITY-CHECK OBJECT 'ZAPP1_AUTH'
    ID 'ACTVT' FIELD '16'.
  IF sy-subrc <> 0.
    MESSAGE 'Access denied: APP1 authorization required.'
      TYPE 'I' DISPLAY LIKE 'E'.
    LEAVE PROGRAM.
  ENDIF.

  CREATE OBJECT go_app.
  gv_up = 'Create SO'.
  gv_hist = 'Display SO history'.
  gv_file = 'Excel file'.
  gv_test = 'Test Run'.
  gv_bsel = 'Selection Parameters'.
  gv_bmod = 'Processing Mode'.
  gv_hsol = 'Sales Order No.'.
  gv_hdat = 'Upload Date'.
  gv_hext = 'External Order ID'.
  gv_hsts = 'Status'.
  CLEAR p_hstat.  "Show All unless the user explicitly filters.
  sscrfields-functxt_01 = 'Download XLSX template'.

AT SELECTION-SCREEN OUTPUT.
  "Filter by the displayed Status / traffic-light meaning, not raw R/V/E/P/C/S.
  IF p_hist = abap_true.
    DATA(lt_hstatus) = VALUE vrm_values(
      ( key = space text = 'All statuses' )
      ( key = 'G' text = 'Green - all confirmed' )
      ( key = 'Y' text = 'Yellow - warnings / pending' )
      ( key = 'D' text = 'Red - errors' )
      ( key = 'C' text = 'Created - any outcome' )
      ( key = 'O' text = 'Confirmed' )
      ( key = 'H' text = 'Created on time' )
      ( key = 'A' text = 'Already created' )
      ( key = 'L' text = 'Confirmed late' )
      ( key = 'B' text = 'Confirmed early' )
      ( key = 'Q' text = 'Partially confirmed' )
      ( key = 'N' text = 'Not confirmed' )
      ( key = 'T' text = 'Validated - ATP pending' )
      ( key = 'W' text = 'Created with warning' )
      ( key = 'U' text = 'Created - ATP unknown' )
      ( key = 'P' text = 'Outcome uncertain' )
      ( key = 'E' text = 'Error' )
      ( key = 'F' text = 'Simulation error' ) ).
    CALL FUNCTION 'VRM_SET_VALUES'
      EXPORTING id = 'P_HSTAT' values = lt_hstatus
      EXCEPTIONS OTHERS = 1.
  ENDIF.
  LOOP AT SCREEN.
    CASE screen-group1.
      WHEN 'UPL'.
        IF p_hist = abap_true.
          screen-active = 0.
        ENDIF.
      WHEN 'HIS'.
        IF p_up = abap_true.
          screen-active = 0.
        ENDIF.
      WHEN OTHERS.
        CONTINUE.
    ENDCASE.
    MODIFY SCREEN.
  ENDLOOP.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.
  go_app->choose_file( ).

AT SELECTION-SCREEN.
  IF sscrfields-ucomm = 'FC01'.
    TRY.
        go_app->template( ).
      CATCH cx_root INTO DATA(lx_template).
        lcl_app=>show_error( lx_template ).
    ENDTRY.
  ELSEIF sscrfields-ucomm = 'ONLI'.
    IF p_up = abap_true.
      IF p_file IS INITIAL.
        MESSAGE 'Please select an APP1 Excel (.xlsx) file before executing.' TYPE 'E'.
      ENDIF.
      FIND REGEX '\.xlsx[[:space:]]*$' IN p_file IGNORING CASE.
      IF sy-subrc <> 0.
        MESSAGE 'Invalid Excel file. Please select an APP1 .xlsx workbook.' TYPE 'E'.
      ENDIF.
      "Perform structural validation before leaving Screen 1.
      "UPLOAD persists a new batch only if file format parsing succeeds.
      TRY.
          go_app->preload( ).
        CATCH zcx_dp_so_app INTO DATA(lx_format).
          MESSAGE lx_format->detail TYPE 'E'.
        CATCH cx_root INTO DATA(lx_file).
          DATA(lv_file_error) = lx_file->get_text( ).
          MESSAGE lv_file_error TYPE 'E'.
      ENDTRY.
    ENDIF.
  ENDIF.

START-OF-SELECTION.
  IF sy-batch = abap_true.
    MESSAGE 'Run this application interactively in SAP GUI.' TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.
  TRY.
      go_app->start( ).
    CATCH cx_root INTO DATA(lx_start).
      lcl_app=>show_error( lx_start ).
  ENDTRY.

MODULE status_0100 OUTPUT.
  SET PF-STATUS 'MAIN'.
  SET TITLEBAR 'T100'.
  TRY.
      go_app->display( ).
    CATCH cx_root INTO DATA(lx_display).
      lcl_app=>show_error( lx_display ).
      go_app->close( ).
      LEAVE TO SCREEN 0.
  ENDTRY.
ENDMODULE.

MODULE exit_0100 INPUT.
  IF go_app->may_leave( ) = abap_false.
    CLEAR gv_okcode.
    RETURN.
  ENDIF.
  go_app->close( ).
  CLEAR gv_okcode.
  LEAVE TO SCREEN 0.
ENDMODULE.

MODULE user_command_0100 INPUT.
  DATA lv_command TYPE sy-ucomm.
  lv_command = gv_okcode.
  CLEAR gv_okcode.
  CASE lv_command.
    WHEN 'ZPEND'.
      TRY.
          go_app->process_pending( ).
        CATCH cx_root INTO DATA(lx_pending).
          lcl_app=>show_error( lx_pending ).
      ENDTRY.
    WHEN 'BACK' OR 'EXIT' OR 'CANC'.
      IF go_app->may_leave( ) = abap_false.
        RETURN.
      ENDIF.
      go_app->close( ).
      LEAVE TO SCREEN 0.
    WHEN OTHERS.
      cl_gui_cfw=>dispatch( ).
  ENDCASE.
ENDMODULE.

CLASS lcl_app IMPLEMENTATION.
  METHOD apply_styles.
    "Presentation grouping: same delivery date -> sum its confirmed quantities.
    TYPES: BEGIN OF ty_confirm_day,
             iso_date TYPE c LENGTH 10,
             qty      TYPE decfloat34,
           END OF ty_confirm_day.
    DATA lt_fields TYPE STANDARD TABLE OF lvc_fname WITH EMPTY KEY.
    lt_fields = VALUE #( ( 'EXTERNAL_ORDER_ID' ) ( 'CUSTOMER' )
      ( 'MATERIAL' ) ( 'QUANTITY' ) ( 'REQUESTED_DATE' )
      ( 'PLANT' ) ( 'UNIT' ) ).

    LOOP AT mt_rows ASSIGNING FIELD-SYMBOL(<row>).
      CLEAR: <row>-cell_styles, <row>-cell_colors,
             <row>-light, <row>-action, <row>-confirmed_date,
             <row>-confirmed_qty_display.

      DATA lv_color TYPE i.
      <row>-light = '2'. "2 = yellow; 1 = red, 3 = green.
      <row>-status_text = status_text( <row>-status ).
      CASE <row>-status.
        WHEN 'V' OR 'E'.
          <row>-light = '1'.
          <row>-status_text = 'Error'.
          "Validation/BAPI failure is RED; never display stale ATP values.
          CLEAR: <row>-confirmed_qty, <row>-unconfirmed_qty,
                 <row>-atp_full_date, <row>-delivery_plan,
                 <row>-atp_status.
        WHEN 'P'.
          <row>-light = '2'.
          <row>-status_text = 'Outcome uncertain'.
        WHEN 'C' OR 'S'.
          IF <row>-atp_status = 'O'.
            <row>-action = 'View Detail'.
            <row>-light = '3'.
            IF <row>-status = 'S'.
              <row>-status_text = 'Already created'.
            ELSE.
              <row>-status_text = 'Created on time'.
            ENDIF.
          ELSEIF <row>-atp_status IS NOT INITIAL.
            <row>-action = 'View Reason'.
            <row>-light = '2'.
            <row>-status_text = 'Created with warning'.
          ELSE.
            <row>-action = 'View Reason'.
            <row>-light = '2'.
            <row>-status_text = 'Created - ATP unknown'.
          ENDIF.
        WHEN 'R'.
          CASE <row>-atp_status.
            WHEN 'O'.
              <row>-action = 'View Result'.
              <row>-light = '3'.
              <row>-status_text = 'Confirmed'.
            WHEN 'L'.
              <row>-light = '2'.
              <row>-status_text = 'Confirmed late'.
              <row>-action = 'View Reason'.
            WHEN 'B'.
              <row>-light = '2'.
              <row>-status_text = 'Confirmed early'.
              <row>-action = 'View Reason'.
            WHEN 'E'.
              <row>-light = '1'.
              <row>-status_text = 'Simulation error'.
              CLEAR <row>-action.
            WHEN 'P'.
              <row>-light = '2'.
              <row>-status_text = 'Partially confirmed'.
              <row>-action = 'View Reason'.
            WHEN 'N'.
              <row>-light = '2'.
              <row>-status_text = 'Not confirmed'.
              <row>-action = 'View Reason'.
            WHEN OTHERS.
              <row>-action = 'View Reason'.
              <row>-light = '2'.
              <row>-status_text = 'Validated - ATP pending'.
          ENDCASE.
        WHEN OTHERS.
          <row>-light = '2'.
      ENDCASE.
      IF <row>-simulation_error IS NOT INITIAL.
        <row>-light = '1'.
        <row>-status_text = 'Simulation error'.
        <row>-message = <row>-simulation_error.
        "Also cover unexpected exceptions not persisted as an ATP snapshot.
        CLEAR: <row>-action, <row>-confirmed_qty, <row>-unconfirmed_qty,
               <row>-atp_full_date, <row>-atp_status,
               <row>-delivery_plan.
      ENDIF.

      "GUI display only: show matching lists of confirmed dates and quantities.
      "The original CONFIRMED_QTY stays as the total for details/CSV/ATP.
      "ATP_FULL_DATE and ATP_STATUS stay unchanged for Green/Yellow/Red.
      DATA lt_date_parts TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      DATA lt_confirm_days TYPE STANDARD TABLE OF ty_confirm_day WITH EMPTY KEY.
      DATA lt_date_labels TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      DATA lt_qty_labels TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      CLEAR: lt_date_parts, lt_confirm_days, lt_date_labels, lt_qty_labels.
      IF <row>-delivery_plan IS NOT INITIAL.
        SPLIT <row>-delivery_plan AT ';' INTO TABLE lt_date_parts.
        LOOP AT lt_date_parts INTO DATA(lv_date_part).
          DATA lv_date_offset TYPE i.
          DATA lv_date_length TYPE i.
          FIND FIRST OCCURRENCE OF REGEX '[0-9]{4}-[0-9]{2}-[0-9]{2}'
            IN lv_date_part
            MATCH OFFSET lv_date_offset MATCH LENGTH lv_date_length.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          DATA(lv_iso_date) = lv_date_part+lv_date_offset(lv_date_length).
          "Backend delivery plan format: YYYY-MM-DD: quantity UNIT.
          DATA lv_date_text TYPE string.
          DATA lv_qty_part TYPE string.
          SPLIT lv_date_part AT ':' INTO lv_date_text lv_qty_part.
          SHIFT lv_qty_part LEFT DELETING LEADING space.
          DATA lv_qty_offset TYPE i.
          DATA lv_qty_length TYPE i.
          FIND FIRST OCCURRENCE OF REGEX '^[0-9]+([.][0-9]+)?'
            IN lv_qty_part
            MATCH OFFSET lv_qty_offset MATCH LENGTH lv_qty_length.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          DATA(lv_qty_token) = lv_qty_part+lv_qty_offset(lv_qty_length).
          DATA lv_qty_value TYPE decfloat34.
          TRY.
              lv_qty_value = CONV decfloat34( lv_qty_token ).
            CATCH cx_sy_conversion_no_number cx_sy_conversion_overflow.
              CONTINUE.
          ENDTRY.
          READ TABLE lt_confirm_days ASSIGNING FIELD-SYMBOL(<day>)
            WITH KEY iso_date = lv_iso_date.
          IF sy-subrc = 0.
            <day>-qty = <day>-qty + lv_qty_value.
          ELSE.
            APPEND VALUE #( iso_date = lv_iso_date qty = lv_qty_value )
              TO lt_confirm_days.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF lt_confirm_days IS NOT INITIAL.
        SORT lt_confirm_days BY iso_date.
        LOOP AT lt_confirm_days INTO DATA(ls_day).
          APPEND |{ ls_day-iso_date+8(2) }.{ ls_day-iso_date+5(2) }.{ ls_day-iso_date(4) }|
            TO lt_date_labels.
          "Packed formatting avoids scientific notation for ordinary SO qty.
          DATA lv_qty_fixed TYPE p LENGTH 16 DECIMALS 3.
          lv_qty_fixed = ls_day-qty.
          DATA(lv_qty_label) = |{ lv_qty_fixed NUMBER = RAW }|.
          IF lv_qty_label CS '.'.
            REPLACE FIRST OCCURRENCE OF REGEX '0+$'
              IN lv_qty_label WITH ''.
            REPLACE FIRST OCCURRENCE OF REGEX '[.]$'
              IN lv_qty_label WITH ''.
          ENDIF.
          APPEND lv_qty_label TO lt_qty_labels.
        ENDLOOP.
        CONCATENATE LINES OF lt_date_labels INTO <row>-confirmed_date
          SEPARATED BY ', '.
        CONCATENATE LINES OF lt_qty_labels INTO <row>-confirmed_qty_display
          SEPARATED BY ', '.
      ELSE.
        "Keep legacy behavior when no parseable delivery plan exists.
        <row>-confirmed_qty_display = <row>-confirmed_qty.
        IF <row>-atp_full_date IS NOT INITIAL.
          DATA(lv_date_fallback) = <row>-atp_full_date.
          <row>-confirmed_date =
            |{ lv_date_fallback+8(2) }.{ lv_date_fallback+5(2) }.{ lv_date_fallback(4) }|.
        ENDIF.
      ENDIF.
      CASE <row>-light.
        WHEN '3'.
          <row>-status_icon = icon_green_light.
          lv_color = 5.
        WHEN '1'.
          <row>-status_icon = icon_red_light.
          lv_color = 6.
        WHEN OTHERS.
          <row>-status_icon = icon_yellow_light.
          lv_color = 3.
      ENDCASE.
      APPEND VALUE lvc_s_scol(
        fname = 'STATUS_TEXT'
        color = VALUE #( col = lv_color int = 1 inv = 0 )
      ) TO <row>-cell_colors.

      "History never allows editing even if an older row is still Ready.
      IF mv_history = abap_true OR mv_history_readonly = abap_true
         OR <row>-can_edit <> abap_true.
        LOOP AT lt_fields INTO DATA(lv_field).
          INSERT VALUE #( fieldname = lv_field
            style = cl_gui_alv_grid=>mc_style_disabled )
            INTO TABLE <row>-cell_styles.
        ENDLOOP.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD sync_edits.
    IF mo_grid IS NOT BOUND. RETURN. ENDIF.
    DATA lv_valid TYPE abap_bool.
    mo_grid->check_changed_data( IMPORTING e_valid = lv_valid ).
    IF lv_valid <> abap_true.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'ALV rejected an edit. Review the cell messages before continuing'.
    ENDIF.
  ENDMETHOD.

  METHOD on_changed.
    LOOP AT er_data_changed->mt_mod_cells INTO DATA(ls_mod).
      READ TABLE mt_rows INTO DATA(ls_row) INDEX ls_mod-row_id.
      DATA(lv_allowed) = abap_false.
      IF sy-subrc = 0 AND mv_history = abap_false
         AND mv_history_readonly = abap_false AND ls_row-can_edit = abap_true.
        CASE ls_mod-fieldname.
          WHEN 'EXTERNAL_ORDER_ID' OR 'CUSTOMER' OR 'MATERIAL' OR 'QUANTITY'
            OR 'REQUESTED_DATE' OR 'PLANT' OR 'UNIT'.
            lv_allowed = abap_true.
        ENDCASE.
      ENDIF.
      IF lv_allowed = abap_false.
        er_data_changed->add_protocol_entry(
          i_msgid = '00' i_msgno = '398' i_msgty = 'E'
          i_msgv1 = 'This field/row is read-only'
          i_fieldname = ls_mod-fieldname i_row_id = ls_mod-row_id ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD on_edit_finished.
    "When editing an allowed cell, ENTER triggers DATA_CHANGED_FINISHED.
    "Schedule DB update on a safe PAI round-trip; never commit in CFW event.
    IF e_modified = abap_true
       AND mv_history = abap_false
       AND mv_history_readonly = abap_false
       AND mv_in_save = abap_false
       AND mv_pending_row IS INITIAL.
      mv_auto_save_requested = abap_true.
      cl_gui_cfw=>set_new_ok_code( new_code = 'ZPEND' ).
    ENDIF.
  ENDMETHOD.

  METHOD has_pending_changes.
    rv_pending = abap_false.
    IF lines( mt_rows ) <> lines( mt_saved ).
      rv_pending = abap_true. RETURN.
    ENDIF.
    LOOP AT mt_rows INTO DATA(ls_row).
      READ TABLE mt_saved INTO DATA(ls_saved)
        WITH KEY batch_id = ls_row-batch_id row_number = ls_row-row_number.
      IF sy-subrc <> 0.
        rv_pending = abap_true. RETURN.
      ENDIF.
      IF ls_row-external_order_id <> ls_saved-external_order_id OR
         ls_row-customer <> ls_saved-customer OR ls_row-material <> ls_saved-material OR
         ls_row-quantity <> ls_saved-quantity OR ls_row-requested_date <> ls_saved-requested_date OR
         ls_row-plant <> ls_saved-plant OR ls_row-unit <> ls_saved-unit.
        rv_pending = abap_true. RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD confirm_discard.
    rv_discard = abap_true.
    IF has_pending_changes( ) = abap_false. RETURN. ENDIF.
    DATA lv_answer TYPE c LENGTH 1.
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING titlebar = 'Unsaved input changes'
        text_question = 'Discard unsaved edits? Press Enter to save and validate them.'
        text_button_1 = 'Discard' text_button_2 = 'Keep editing'
        default_button = '2' display_cancel_button = abap_true
      IMPORTING answer = lv_answer
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0 OR lv_answer <> '1'.
      rv_discard = abap_false.
    ELSE.
      mt_rows = mt_saved.
    ENDIF.
  ENDMETHOD.

  METHOD may_leave.
    rv_leave = abap_false.
    TRY.
        sync_edits( ).
        rv_leave = confirm_discard( ).
      CATCH cx_root INTO DATA(lx_leave).
        show_error( lx_leave ).
    ENDTRY.
  ENDMETHOD.

  METHOD save_validate.
    IF mv_history = abap_true OR mv_history_readonly = abap_true
       OR mv_batch IS INITIAL.
      MESSAGE 'This is a read-only History view.' TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    sync_edits( ).
    DATA ls_update TYPE ty_update.
    DATA lt_changed_ids TYPE tt_row_ids.
    ls_update-batch_id = mv_batch.
    LOOP AT mt_rows INTO DATA(ls_row).
      READ TABLE mt_saved INTO DATA(ls_saved)
        WITH KEY batch_id = ls_row-batch_id row_number = ls_row-row_number.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = 'ALV snapshot is inconsistent; reload batch'.
      ENDIF.
      IF ls_row-external_order_id = ls_saved-external_order_id AND
         ls_row-customer = ls_saved-customer AND
         ls_row-material = ls_saved-material AND
         ls_row-quantity = ls_saved-quantity AND
         ls_row-requested_date = ls_saved-requested_date AND
         ls_row-plant = ls_saved-plant AND ls_row-unit = ls_saved-unit.
        CONTINUE.
      ENDIF.
      IF ls_saved-can_edit <> abap_true OR ls_saved-data_version <= 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
          |Row { ls_row-row_number } cannot be edited.|.
      ENDIF.
      APPEND VALUE ty_edit_row(
        row_number = |{ ls_row-row_number }|
        data_version = ls_saved-data_version
        external_order_id = CONV string( ls_row-external_order_id )
        customer = CONV string( ls_row-customer )
        material = CONV string( ls_row-material )
        quantity = CONV string( ls_row-quantity )
        requested_date = CONV string( ls_row-requested_date )
        plant = CONV string( ls_row-plant )
        unit = CONV string( ls_row-unit )
      ) TO ls_update-rows.
      APPEND ls_row-row_number TO lt_changed_ids.
    ENDLOOP.
    IF ls_update-rows IS INITIAL.
      MESSAGE 'No changed rows to save.' TYPE 'S'.
      RETURN.
    ENDIF.
    DATA(lv_count) = lines( ls_update-rows ).
    DATA(lv_payload) = /ui2/cl_json=>serialize(
      data = ls_update pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
    "Backend compares draft DATA_VERSION, validates input and commits.
    DATA(ls_result) = request( iv_operation = 'UPDATE' iv_payload = lv_payload ).
    set_result( ls_result ).
    DATA(lv_queue_create) = abap_false.
    IF mv_test_mode = abap_true.
      simulate_ready( it_only_rows = lt_changed_ids ).
    ELSE.
      "Only offer creation for changed rows which now pass validation.
      "Never create SO from Save & Validate without explicit confirmation.
      LOOP AT mt_rows INTO DATA(ls_revalidated_row).
        IF ls_revalidated_row-status <> 'R' OR
           ls_revalidated_row-sales_order IS NOT INITIAL.
          CONTINUE.
        ENDIF.
        READ TABLE lt_changed_ids WITH KEY
          table_line = ls_revalidated_row-row_number TRANSPORTING NO FIELDS.
        IF sy-subrc = 0.
          lv_queue_create = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.
    redraw( ).
    IF lv_queue_create = abap_true.
      "Enter autosave uses PAI; confirmation is a separate PAI round-trip.
      mt_pending_create_ids = lt_changed_ids.
      cl_gui_cfw=>set_new_ok_code( new_code = 'ZPEND' ).
    ENDIF.
    DATA lv_invalid TYPE i.
    LOOP AT mt_rows TRANSPORTING NO FIELDS WHERE status = 'V'.
      lv_invalid = lv_invalid + 1.
    ENDLOOP.
    IF lv_invalid > 0.
      MESSAGE |Saved { lv_count } changed rows; { lv_invalid } invalid rows remain.| TYPE 'S' DISPLAY LIKE 'W'.
    ELSEIF lv_queue_create = abap_true.
      MESSAGE |Validated { lv_count } changed rows. Confirm any real creation in the following dialog.| TYPE 'S'.
    ELSE.
      MESSAGE |Saved and validated { lv_count } changed rows. No SO was created.| TYPE 'S'.
    ENDIF.
  ENDMETHOD.

  METHOD simulate_ready.
    IF mv_history = abap_true OR mv_batch IS INITIAL.
      RETURN.
    ENDIF.
    DATA: lv_done TYPE i,
          lv_failed TYPE i,
          lv_skipped TYPE i,
          lv_first_error TYPE string.
    TYPES: BEGIN OF ty_sim_failure,
             row_number TYPE zdpso_row-row_number,
             message TYPE c LENGTH 255,
           END OF ty_sim_failure.
    DATA lt_failures TYPE STANDARD TABLE OF ty_sim_failure WITH EMPTY KEY.
    DATA lt_done_ids TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    DATA(lt_candidates) = mt_rows.
    LOOP AT lt_candidates INTO DATA(ls_row).
      IF ls_row-status <> 'R' OR ls_row-sales_order IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      IF it_only_rows IS NOT INITIAL.
        READ TABLE it_only_rows WITH KEY table_line = ls_row-row_number
          TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0. CONTINUE. ENDIF.
      ENDIF.
      DATA(lv_source_id) = to_upper( condense( CONV string( ls_row-external_order_id ) ) ).
      INSERT lv_source_id INTO TABLE lt_done_ids.
      IF sy-subrc <> 0. CONTINUE. ENDIF.
      DATA lt_members TYPE tt_member_versions.
      CLEAR lt_members.
      LOOP AT mt_rows INTO DATA(ls_sibling).
        IF to_upper( condense( CONV string( ls_sibling-external_order_id ) ) ) <> lv_source_id.
          CONTINUE.
        ENDIF.
        APPEND VALUE #( row_number = |{ ls_sibling-row_number }|
          data_version = ls_sibling-data_version ) TO lt_members.
      ENDLOOP.
      "Manual Schedules are also simulated via ORDER_SCHEDULE_IN.
      IF ls_row-data_version <= 0.
        lv_skipped = lv_skipped + 1.
        CONTINUE.
      ENDIF.
      DATA(ls_selection) = VALUE ty_selection(
        batch_id = mv_batch
        row_number = |{ ls_row-row_number }|
        data_version = ls_row-data_version members = lt_members ).
      DATA(lv_payload) = /ui2/cl_json=>serialize(
        data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
      TRY.
          DATA(ls_sim_result) = request(
            iv_operation = 'SIMULATE' iv_payload = lv_payload ).
          lv_done = lv_done + 1.
        CATCH zcx_dp_so_app INTO DATA(lx_sim).
          lv_failed = lv_failed + 1.
          APPEND VALUE #( row_number = ls_row-row_number
            message = lx_sim->detail ) TO lt_failures.
          IF lv_first_error IS INITIAL.
            lv_first_error = lx_sim->detail.
          ENDIF.
      ENDTRY.
    ENDLOOP.
    "Refresh persisted preview values. SIMULATE never creates an SO.
    load_batch( mv_batch ).
    LOOP AT lt_failures INTO DATA(ls_failure).
      READ TABLE mt_rows ASSIGNING FIELD-SYMBOL(<failed_row>)
        WITH KEY row_number = ls_failure-row_number.
      IF sy-subrc = 0.
        <failed_row>-simulation_error = ls_failure-message.
      ENDIF.
    ENDLOOP.
    apply_styles( ).
    MESSAGE |Test Run: { lv_done } order(s) checked, { lv_skipped } skipped, { lv_failed } failed. { lv_first_error }| TYPE 'S'.
  ENDMETHOD.

  METHOD show_error.
    IF ix_error IS INSTANCE OF zcx_dp_so_app.
      DATA(lx_app) = CAST zcx_dp_so_app( ix_error ).
      MESSAGE lx_app->detail TYPE 'S' DISPLAY LIKE 'E'.
    ELSE.
      DATA(lv_text) = ix_error->get_text( ).
      MESSAGE lv_text TYPE 'S' DISPLAY LIKE 'E'.
    ENDIF.
  ENDMETHOD.

  METHOD request.
    " APP1: Defense in depth for every operation invoked by this GUI.
    AUTHORITY-CHECK OBJECT 'ZAPP1_AUTH'
      ID 'ACTVT' FIELD '16'.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Access denied: APP1 authorization required'.
    ENDIF.

    DATA(lv_json) = zcl_dp_so_app=>execute(
      iv_operation = iv_operation iv_payload = iv_payload ).
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_json
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
      CHANGING data = rs_result ).
    IF rs_result-batch_id IS INITIAL.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Backend response contains no Batch ID; check the JSON response.'.
    ENDIF.
  ENDMETHOD.
  METHOD start.
    "New Execute is independent: upload parses and validates original XLSX.
    "Format failures abort before Screen 0100. Invalid master data rows
    "are still loaded into the editable ALV with their individual messages.
    mv_from_upload = p_up.
    mv_test_mode = abap_false.
    mv_history_readonly = abap_false.
    IF p_up = abap_true AND p_test = abap_true.
      mv_test_mode = abap_true.
    ENDIF.
    IF p_up = abap_true.
      "The file has already been parsed/uploaded once in ONLI.
      "Do not repeat any UPLOAD here or create a duplicate batch.
      IF mv_batch IS INITIAL.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = 'Execute validation did not complete: no new batch'.
      ENDIF.
      IF p_test = abap_true.
        simulate_ready( ).  "No SO documents are created in Test Run.
      ELSE.
        create_after_upload( ).  "Real creation only after explicit popup.
      ENDIF.
    ELSE.
      history( ).
    ENDIF.
    CALL SCREEN 0100.
  ENDMETHOD.

  METHOD preload.
    "Called only after Execute (F8), never during file selection (F4).
    upload( ).
  ENDMETHOD.

METHOD create_after_upload.
    "Choose source orders, then include every visible, reviewed sibling.
    DATA lt_order_ids TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    LOOP AT mt_rows INTO DATA(ls_choose).
      IF ls_choose-status <> 'R' OR ls_choose-sales_order IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      IF it_only_rows IS NOT INITIAL.
        READ TABLE it_only_rows WITH KEY table_line = ls_choose-row_number TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0. CONTINUE. ENDIF.
      ENDIF.
      INSERT to_upper( condense( CONV string( ls_choose-external_order_id ) ) ) INTO TABLE lt_order_ids.
    ENDLOOP.
    IF lt_order_ids IS INITIAL.
      MESSAGE 'No Ready orders. Correct invalid items first.' TYPE 'S' DISPLAY LIKE 'W'.
      RETURN.
    ENDIF.
    DATA lt_hidden TYPE lvc_t_fidx.
    IF mo_grid IS BOUND.
      mo_grid->get_filtered_entries( IMPORTING et_filtered_entries = lt_hidden ).
    ENDIF.
    DATA lt_candidates TYPE tt_alv.
    LOOP AT mt_rows INTO DATA(ls_row).
      DATA(lv_index) = sy-tabix.
      DATA(lv_id) = to_upper( condense( CONV string( ls_row-external_order_id ) ) ).
      READ TABLE lt_order_ids WITH TABLE KEY table_line = lv_id TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0. CONTINUE. ENDIF.
      IF ls_row-status <> 'R' OR ls_row-sales_order IS NOT INITIAL OR ls_row-data_version <= 0.
        MESSAGE 'A chosen order has an invalid/unreviewed item. Correct and review all its items before creation.'
          TYPE 'S' DISPLAY LIKE 'W'.
        RETURN.
      ENDIF.
      READ TABLE lt_hidden WITH TABLE KEY table_line = lv_index TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        MESSAGE 'A chosen order has filtered-out items. Clear the filter and review the complete order first.'
          TYPE 'S' DISPLAY LIKE 'W'.
        RETURN.
      ENDIF.
      APPEND ls_row TO lt_candidates.
    ENDLOOP.
    DATA lv_answer TYPE c LENGTH 1.
    DATA(lv_question) = |Create { lines( lt_order_ids ) } real SO(s), containing all { lines( lt_candidates ) } reviewed items?|.
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING titlebar = 'Confirm complete Sales Order creation'
        text_question = lv_question text_button_1 = 'Create SO'
        text_button_2 = 'Cancel' default_button = '2' display_cancel_button = abap_true
      IMPORTING answer = lv_answer EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0 OR lv_answer <> '1'. RETURN. ENDIF.
    "Shortage priority: earliest Requested Delivery Date first.
    "Order date = earliest item date (same as BAPI header REQ_DATE_H).
    "Same date: keep Excel file order (first row number of the order).
    TYPES: BEGIN OF ty_create_order,
             req_date  TYPE c LENGTH 10,
             first_row TYPE zdpso_row-row_number,
             order_id  TYPE string,
           END OF ty_create_order.
    DATA lt_create_orders TYPE STANDARD TABLE OF ty_create_order WITH EMPTY KEY.
    LOOP AT lt_candidates INTO ls_row.
      lv_id = to_upper( condense( CONV string( ls_row-external_order_id ) ) ).
      DATA(lv_item_date) = ls_row-req_date_iso.
      IF lv_item_date IS INITIAL.
        lv_item_date = '9999-12-31'. "Defensive: unknown date goes last.
      ENDIF.
      READ TABLE lt_create_orders ASSIGNING FIELD-SYMBOL(<create_order>)
        WITH KEY order_id = lv_id.
      IF sy-subrc <> 0.
        APPEND VALUE #( req_date = lv_item_date first_row = ls_row-row_number
          order_id = lv_id ) TO lt_create_orders.
      ELSE.
        IF lv_item_date < <create_order>-req_date.
          <create_order>-req_date = lv_item_date.
        ENDIF.
        IF ls_row-row_number < <create_order>-first_row.
          <create_order>-first_row = ls_row-row_number.
        ENDIF.
      ENDIF.
    ENDLOOP.
    SORT lt_create_orders BY req_date first_row.

    DATA lv_count TYPE i.
    DATA lv_stop TYPE string.
    LOOP AT lt_create_orders INTO DATA(ls_create_order).
      lv_id = ls_create_order-order_id.
      "Anchor row = first Excel row of this source order.
      READ TABLE lt_candidates INTO ls_row
        WITH KEY row_number = ls_create_order-first_row.
      IF sy-subrc <> 0. CONTINUE. ENDIF.
      DATA lt_members TYPE tt_member_versions.
      CLEAR lt_members.
      LOOP AT lt_candidates INTO DATA(ls_sibling).
        IF to_upper( condense( CONV string( ls_sibling-external_order_id ) ) ) <> lv_id.
          CONTINUE.
        ENDIF.
        APPEND VALUE #( row_number = |{ ls_sibling-row_number }|
          data_version = ls_sibling-data_version ) TO lt_members.
      ENDLOOP.
      DATA(ls_selection) = VALUE ty_selection( batch_id = mv_batch
        row_number = |{ ls_row-row_number }| data_version = ls_row-data_version members = lt_members ).
      DATA(lv_payload) = /ui2/cl_json=>serialize(
        data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
      TRY.
          DATA(ls_response) = request( iv_operation = 'CREATE' iv_payload = lv_payload ).
          lv_count = lv_count + 1.
        CATCH cx_root INTO DATA(lx_create).
          IF lx_create IS INSTANCE OF zcx_dp_so_app.
            DATA(lx_app) = CAST zcx_dp_so_app( lx_create ).
            lv_stop = lx_app->detail.
          ELSE.
            lv_stop = lx_create->get_text( ).
          ENDIF.
          EXIT.
      ENDTRY.
    ENDLOOP.
    load_batch( mv_batch ).
    IF lv_stop IS NOT INITIAL.
      MESSAGE |Stopped: { lv_stop }. Review saved results before any retry.| TYPE 'S' DISPLAY LIKE 'E'.
    ELSE.
      MESSAGE |Processed { lv_count } source order(s). Review SO numbers and item statuses.| TYPE 'S'.
    ENDIF.
  ENDMETHOD.


  METHOD choose_file.
    DATA: lt_files TYPE filetable, lv_count TYPE i.
    cl_gui_frontend_services=>file_open_dialog(
      EXPORTING window_title = 'Select APP1 XLSX workbook'
        default_extension = 'xlsx'
        file_filter = 'Excel workbook (*.xlsx)|*.xlsx|'
        multiselection = abap_false
      CHANGING file_table = lt_files rc = lv_count
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      MESSAGE 'Cannot open file chooser in this SAP GUI.' TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    IF lv_count > 0.
      READ TABLE lt_files INTO DATA(ls_file) INDEX 1.
      p_file = ls_file-filename.
    ENDIF.
  ENDMETHOD.

    METHOD upload.
    DATA: lt_binary TYPE solix_tab,
          lv_length TYPE i,
          lv_xlsx TYPE xstring,
          ls_upload TYPE ty_upload,
          lt_parts TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA(lv_filename) = CONV string( p_file ).
    FIND REGEX '\.xlsx$' IN lv_filename IGNORING CASE.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Only .xlsx Excel workbooks are accepted'.
    ENDIF.
    cl_gui_frontend_services=>gui_upload(
      EXPORTING filename = lv_filename filetype = 'BIN'
      IMPORTING filelength = lv_length
      CHANGING data_tab = lt_binary
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
        'Cannot read local file. Save and close Excel, then select the file again.'.
    ENDIF.
    IF lv_length <= 0 OR lv_length > 5242880.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Select a nonempty XLSX file up to 5 MiB.'.
    ENDIF.
    CALL FUNCTION 'SCMS_BINARY_TO_XSTRING'
      EXPORTING input_length = lv_length
      IMPORTING buffer = lv_xlsx
      TABLES binary_tab = lt_binary
      EXCEPTIONS failed = 1 OTHERS = 2.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Could not convert uploaded file to binary content.'.
    ENDIF.
    DATA lv_zip_sig TYPE x LENGTH 4 VALUE '504B0304'.
    IF xstrlen( lv_xlsx ) < 4.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Invalid XLSX: missing ZIP file header'.
    ENDIF.
    IF lv_xlsx(4) <> lv_zip_sig.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'File is not an XLSX ZIP container'.
    ENDIF.
    CALL FUNCTION 'SCMS_BASE64_ENCODE_STR'
      EXPORTING input = lv_xlsx
      IMPORTING output = ls_upload-content_base64.
    "Send only the base filename, never the user's complete local path.
    REPLACE ALL OCCURRENCES OF '\' IN lv_filename WITH '/'.
    SPLIT lv_filename AT '/' INTO TABLE lt_parts.
    READ TABLE lt_parts INTO ls_upload-file_name INDEX lines( lt_parts ).

ls_upload-allow_partial = abap_false. "UI option removed; default standard setting.

DATA(lv_payload) = /ui2/cl_json=>serialize(
  data = ls_upload
  pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
    set_result( request( iv_operation = 'UPLOAD' iv_payload = lv_payload ) ).
    MESSAGE |Batch { mv_batch } uploaded. Review results before creating orders.| TYPE 'S'.
  ENDMETHOD.

  METHOD load_batch.
    DATA(ls_selection) = VALUE ty_selection( batch_id = to_upper( iv_batch ) ).
    DATA(lv_payload) = /ui2/cl_json=>serialize(
      data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
    set_result( request( iv_operation = 'REFRESH' iv_payload = lv_payload ) ).
  ENDMETHOD.

METHOD set_result.
    CLEAR mt_rows.
    mv_batch = is_result-batch_id.
    mv_history = abap_false.
    mv_history_readonly = abap_false.
    LOOP AT is_result-rows INTO DATA(ls_row).
      DATA(ls_alv) = VALUE ty_alv(
        batch_id = mv_batch row_number = ls_row-row_number
        external_order_id = ls_row-external_order_id customer = ls_row-customer
        material = ls_row-material quantity = ls_row-quantity unit = ls_row-unit
        requested_date = ls_row-requested_date plant = ls_row-plant
        req_date_iso = ls_row-requested_date
        status = ls_row-status status_text = status_text( CONV #( ls_row-status ) )
        sales_order = ls_row-sales_order item_number = ls_row-item_number message = ls_row-message
        so_quantity = ls_row-so_quantity confirmed_qty = ls_row-confirmed_qty
        unconfirmed_qty = ls_row-unconfirmed_qty atp_unit = ls_row-atp_unit
        atp_status = ls_row-atp_status atp_full_date = ls_row-atp_date
        delivery_plan = ls_row-delivery_plan
        initial_conf_date = ls_row-initial_conf_date
        initial_conf_qty = ls_row-initial_conf_qty can_edit = ls_row-can_edit
        data_version = ls_row-data_version edit_note = ls_row-edit_note ).
      "Keep normalized values for created/uncertain results; show raw drafts
      "for ordinary uncreated rows, including invalid numbers and dates.
      IF ls_row-draft_available = abap_true AND ls_row-sales_order IS INITIAL
         AND ( ls_row-status = 'R' OR ls_row-status = 'V' OR ls_row-status = 'E' ).
        ls_alv-external_order_id = ls_row-raw_ext_id.
        ls_alv-customer = ls_row-raw_customer.
        ls_alv-material = ls_row-raw_material.
        ls_alv-quantity = ls_row-raw_qty.
        ls_alv-requested_date = ls_row-raw_req_date.
        ls_alv-plant = ls_row-raw_plant.
        ls_alv-unit = ls_row-raw_unit.
      ENDIF.
      APPEND ls_alv TO mt_rows.
    ENDLOOP.
    apply_styles( ).
    mt_saved = mt_rows.
  ENDMETHOD.


  METHOD history.
    AUTHORITY-CHECK OBJECT 'V_VBAK_VKO'
      ID 'ACTVT' FIELD '01' ID 'VKORG' FIELD 'DP01'
      ID 'VTWEG' FIELD 'DP' ID 'SPART' FIELD 'DP'.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
        'Missing Sales Order create authorization for DP01/DP/DP'.
    ENDIF.
    DATA lt_batches TYPE STANDARD TABLE OF zdpso_batch WITH EMPTY KEY.
    DATA lt_all_rows TYPE tt_alv.
    DATA: lv_created_date TYPE d,
          lv_created_time TYPE t,
          lv_matched_batches TYPE i.

    "Search batches owned by this SAP user, newest first. Applying the
    "filters BEFORE the 20-batch limit allows finding older matching data.
    "This changes neither the stored batch nor any Sales Order.
    SELECT * FROM zdpso_batch INTO TABLE lt_batches
      WHERE created_by = sy-uname ORDER BY created_at DESCENDING.
    LOOP AT lt_batches INTO DATA(ls_batch).
      IF s_hdat[] IS NOT INITIAL.
        CLEAR: lv_created_date, lv_created_time.
        CONVERT TIME STAMP ls_batch-created_at TIME ZONE sy-zonlo
          INTO DATE lv_created_date TIME lv_created_time.
        IF lv_created_date NOT IN s_hdat.
          CONTINUE.
        ENDIF.
      ENDIF.

      "Reuse the backend-owned REFRESH output, including persisted ATP data.
      DATA(ls_selection) = VALUE ty_selection( batch_id = ls_batch-batch_id ).
      DATA(lv_payload) = /ui2/cl_json=>serialize(
        data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
      DATA(ls_result) = request( iv_operation = 'REFRESH' iv_payload = lv_payload ).
      set_result( ls_result ).
      DATA(lv_batch_has_match) = abap_false.
      LOOP AT mt_rows INTO DATA(ls_hist_row).
        IF s_hso[] IS NOT INITIAL AND ls_hist_row-sales_order NOT IN s_hso.
          CONTINUE.
        ENDIF.
        IF s_hext[] IS NOT INITIAL AND ls_hist_row-external_order_id NOT IN s_hext.
          CONTINUE.
        ENDIF.
        "The row is styled by set_result; compare exactly what Status displays.
        DATA(lv_status_matches) = abap_true.
        CASE p_hstat.
          WHEN 'G'.
            IF ls_hist_row-light <> '3'. lv_status_matches = abap_false. ENDIF.
          WHEN 'Y'.
            IF ls_hist_row-light <> '2'. lv_status_matches = abap_false. ENDIF.
          WHEN 'D'.
            IF ls_hist_row-light <> '1'. lv_status_matches = abap_false. ENDIF.
          WHEN 'C'.
            IF ls_hist_row-status <> 'C' AND ls_hist_row-status <> 'S'.
              lv_status_matches = abap_false.
            ENDIF.
          WHEN 'O'.
            IF ls_hist_row-status_text <> 'Confirmed'. lv_status_matches = abap_false. ENDIF.
          WHEN 'H'.
            IF ls_hist_row-status_text <> 'Created on time'. lv_status_matches = abap_false. ENDIF.
          WHEN 'A'.
            IF ls_hist_row-status_text <> 'Already created'. lv_status_matches = abap_false. ENDIF.
          WHEN 'L'.
            IF ls_hist_row-status_text <> 'Confirmed late'. lv_status_matches = abap_false. ENDIF.
          WHEN 'B'.
            IF ls_hist_row-status_text <> 'Confirmed early'. lv_status_matches = abap_false. ENDIF.
          WHEN 'Q'.
            IF ls_hist_row-status_text <> 'Partially confirmed'. lv_status_matches = abap_false. ENDIF.
          WHEN 'N'.
            IF ls_hist_row-status_text <> 'Not confirmed'. lv_status_matches = abap_false. ENDIF.
          WHEN 'T'.
            IF ls_hist_row-status_text <> 'Validated - ATP pending'. lv_status_matches = abap_false. ENDIF.
          WHEN 'W'.
            IF ls_hist_row-status_text <> 'Created with warning'. lv_status_matches = abap_false. ENDIF.
          WHEN 'U'.
            IF ls_hist_row-status_text <> 'Created - ATP unknown'. lv_status_matches = abap_false. ENDIF.
          WHEN 'P'.
            IF ls_hist_row-status_text <> 'Outcome uncertain'. lv_status_matches = abap_false. ENDIF.
          WHEN 'E'.
            IF ls_hist_row-status_text <> 'Error'. lv_status_matches = abap_false. ENDIF.
          WHEN 'F'.
            IF ls_hist_row-status_text <> 'Simulation error'. lv_status_matches = abap_false. ENDIF.
        ENDCASE.
        IF lv_status_matches = abap_false.
          CONTINUE.
        ENDIF.
        APPEND ls_hist_row TO lt_all_rows.
        lv_batch_has_match = abap_true.
      ENDLOOP.
      IF lv_batch_has_match = abap_true.
        lv_matched_batches = lv_matched_batches + 1.
        IF lv_matched_batches >= 20.
          EXIT.
        ENDIF.
      ENDIF.
    ENDLOOP.
    mt_rows = lt_all_rows.
    CLEAR mv_batch.
    mv_history = abap_true.
    mv_from_upload = abap_false.
    mv_history_readonly = abap_true.
    apply_styles( ).
    mt_saved = mt_rows.
  ENDMETHOD.

  METHOD status_text.
    CASE iv_status.
      WHEN 'R'. rv_text = 'Ready'.
      WHEN 'V'. rv_text = 'Invalid'.
      WHEN 'E'. rv_text = 'Failed'.
      WHEN 'P'. rv_text = 'In progress / uncertain'.
      WHEN 'C'. rv_text = 'Created'.
      WHEN 'S'. rv_text = 'Already created'.
      WHEN OTHERS. rv_text = 'Unknown'.
    ENDCASE.
  ENDMETHOD.
  METHOD fieldcatalog.
    DATA ls_fcat TYPE lvc_s_fcat.
    DATA lv_input_sample TYPE c LENGTH 255.
    DATA lv_input_bytes TYPE i.
    DESCRIBE FIELD lv_input_sample LENGTH lv_input_bytes IN BYTE MODE.
    DEFINE add_column.
      CLEAR ls_fcat.
      ls_fcat-fieldname = &1.
      ls_fcat-coltext = &2.
      ls_fcat-scrtext_l = &2.
      ls_fcat-scrtext_m = &2.
      ls_fcat-outputlen = &3.
      ls_fcat-col_opt = abap_false.
      ls_fcat-datatype = 'CHAR'.
      ls_fcat-no_convext = abap_true.
      APPEND ls_fcat TO rt_fcat.
    END-OF-DEFINITION.

    "Technical row ID, batch ID and internal ATP unit remain hidden.
    "Keep columns compact to display Action/Sales Order without scrolling.
    add_column 'EXTERNAL_ORDER_ID' 'External Order ID' 19.
    add_column 'CUSTOMER' 'Customer' 10.
    add_column 'ITEM_NUMBER' 'Item' 7.
    add_column 'MATERIAL' 'Material' 16.
    add_column 'QUANTITY' 'Req. Qty' 11.
    add_column 'UNIT' 'Unit' 5.
    add_column 'REQUESTED_DATE' 'Req. Date' 12.
    add_column 'PLANT' 'Plant' 6.
    add_column 'STATUS_TEXT' 'Status' 21.

    "Row action and clickable SO number stay near the left edge.
    add_column 'ACTION' 'Action' 13.
    IF mv_test_mode = abap_false OR mv_history = abap_true.
      add_column 'SALES_ORDER' 'Sales Order' 12.
    ENDIF.

    "List of confirmed quantities, positional match with Conf. Dates.
    "Total confirmed quantity is still available in View Reason / CSV.
    add_column 'CONFIRMED_QTY_DISPLAY' 'Conf. Qty' 18.
    "Show all distinct confirmed dates; source is confirmed SO schedule lines.
    "Wider text column fits 12.11.2026, 18.11.2026 in one ALV cell.
    add_column 'CONFIRMED_DATE' 'Conf. Dates' 25.
    add_column 'UNCONFIRMED_QTY' 'Unconf. Qty' 13.
    add_column 'MESSAGE' 'Message' 30.

    LOOP AT rt_fcat ASSIGNING FIELD-SYMBOL(<fc>).
      CASE <fc>-fieldname.
        WHEN 'EXTERNAL_ORDER_ID' OR 'CUSTOMER' OR 'MATERIAL'
          OR 'QUANTITY' OR 'UNIT' OR 'REQUESTED_DATE' OR 'PLANT'.
          <fc>-edit = abap_true.
          <fc>-lowercase = abap_true.
          <fc>-inttype = 'C'.
          <fc>-intlen = lv_input_bytes.
        WHEN 'ACTION' OR 'SALES_ORDER' OR 'MESSAGE'.
          <fc>-hotspot = abap_true.
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

METHOD display.
    IF mo_grid IS BOUND.
      RETURN.
    ENDIF.
    CREATE OBJECT mo_container
      EXPORTING container_name = 'CC_APP1'
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
        'Cannot create CC_APP1. Check screen 0100 custom control.'.
    ENDIF.
    CREATE OBJECT mo_grid
      EXPORTING i_parent = mo_container
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Cannot create ALV Grid.'.
    ENDIF.
    SET HANDLER me->on_changed FOR mo_grid.
    SET HANDLER me->on_edit_finished FOR mo_grid.
    SET HANDLER me->on_hotspot FOR mo_grid.
    SET HANDLER me->on_toolbar FOR mo_grid.
    SET HANDLER me->on_toolbar_command FOR mo_grid.
    apply_styles( ).
    DATA(lt_fcat) = fieldcatalog( ).
    DATA(ls_layout) = VALUE lvc_s_layo(
      zebra = abap_true sel_mode = 'A' stylefname = 'CELL_STYLES'
      ctab_fname = 'CELL_COLORS' excp_fname = 'LIGHT' excp_led = abap_true
      no_toolbar = abap_false cwidth_opt = abap_false ).
    IF mv_history = abap_true.
      ls_layout-grid_title = 'SO History - Refresh reads saved confirmation (not PO date)'.
    ELSE.
      ls_layout-grid_title = |Batch { mv_batch } - Enter: validate; click Action / SO / Message|.
    ENDIF.
    mo_grid->set_table_for_first_display(
      EXPORTING is_layout = ls_layout
      CHANGING it_outtab = mt_rows it_fieldcatalog = lt_fcat
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Cannot display ALV. Check program activation and field catalog.'.
    ENDIF.
    mo_grid->register_edit_event(
      EXPORTING i_event_id = cl_gui_alv_grid=>mc_evt_enter
      EXCEPTIONS error = 1 OTHERS = 2 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot register ALV Enter event'.
    ENDIF.
    mo_grid->set_ready_for_input( i_ready_for_input = 1 ).
  ENDMETHOD.
  METHOD on_toolbar.
    "Keep the native SAP ALV Filter, remove all unrelated standard buttons.
    "Only program functions appropriate to the mode are visible.
    DATA ls_filter TYPE stb_button.
    DATA ls_delete_filter TYPE stb_button.
    DATA lv_has_filter TYPE abap_bool.
    DATA lv_has_delete TYPE abap_bool.
    CLEAR: ls_filter, ls_delete_filter.
    READ TABLE e_object->mt_toolbar INTO ls_filter
      WITH KEY function = cl_gui_alv_grid=>mc_mb_filter.
    IF sy-subrc = 0.
      lv_has_filter = abap_true.
    ELSE.
      READ TABLE e_object->mt_toolbar INTO ls_filter
        WITH KEY function = cl_gui_alv_grid=>mc_fc_filter.
      IF sy-subrc = 0.
        lv_has_filter = abap_true.
      ENDIF.
    ENDIF.
    READ TABLE e_object->mt_toolbar INTO ls_delete_filter
      WITH KEY function = cl_gui_alv_grid=>mc_fc_delete_filter.
    IF sy-subrc = 0.
      lv_has_delete = abap_true.
    ENDIF.

    CLEAR e_object->mt_toolbar.
    IF mv_history = abap_true.
      APPEND VALUE stb_button(
        function = 'ZHREF' text = 'Refresh History'
        quickinfo = 'Re-run SAP ATP for displayed SOs, then reload VBEP'
        butn_type = 0 ) TO e_object->mt_toolbar.
      APPEND VALUE stb_button(
        function = 'ZDEL' text = 'Delete'
        quickinfo = 'Delete one uncreated APP1 row, including legacy errors; protects SAP SOs'
        butn_type = 0 ) TO e_object->mt_toolbar.
    ELSE.
      APPEND VALUE stb_button(
        function = 'ZIMP' text = 'Import Excel'
        quickinfo = 'Choose another XLSX file and validate it'
        butn_type = 0 ) TO e_object->mt_toolbar.
      IF lv_has_filter = abap_true.
        APPEND ls_filter TO e_object->mt_toolbar.
      ELSE.
        "Fallback still calls the SAP standard ALV Filter command.
        APPEND VALUE stb_button(
          function = cl_gui_alv_grid=>mc_fc_filter
          text = 'Filter' quickinfo = 'SAP ALV Filter'
          butn_type = 0 ) TO e_object->mt_toolbar.
      ENDIF.
      IF lv_has_delete = abap_true.
        APPEND ls_delete_filter TO e_object->mt_toolbar.
      ENDIF.
      APPEND VALUE stb_button(
        function = 'ZVAL' text = 'Validate'
        quickinfo = 'Save corrected ALV cells and validate again'
        butn_type = 0 ) TO e_object->mt_toolbar.
      APPEND VALUE stb_button(
        function = 'ZDEL' text = 'Delete'
        quickinfo = 'Delete one uncreated APP1 row, including legacy errors; protects SAP SOs'
        butn_type = 0 ) TO e_object->mt_toolbar.
    ENDIF.
  ENDMETHOD.

  METHOD on_toolbar_command.
    "Backend operations are deferred to standard PAI, not the CFW event.
    CASE e_ucomm.
      WHEN 'ZHREF' OR 'ZIMP' OR 'ZVAL' OR 'ZDEL'.
        mv_pending_toolbar = e_ucomm.
        cl_gui_cfw=>set_new_ok_code( new_code = 'ZPEND' ).
    ENDCASE.
  ENDMETHOD.

  METHOD delete_selected.
    "Only APP1 draft/Test Run data can be deleted. Never delete real SD documents.
    IF mo_grid IS NOT BOUND.
      RETURN.
    ENDIF.
    sync_edits( ).
    IF has_pending_changes( ) = abap_true.
      MESSAGE 'Save and validate your edits before deleting a row.'
        TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    DATA(lt_selected) = selected( ).
    IF lines( lt_selected ) <> 1.
      MESSAGE 'Select exactly one row using the checkbox at the far left.'
        TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    READ TABLE lt_selected INTO DATA(ls_delete) INDEX 1.
    "Only delete APP1 history records that have NOT created a Sales Order.
    "An uncertain/in-progress row may conceal a successful SAP commit.
    IF ls_delete-sales_order IS NOT INITIAL OR
       ls_delete-status = 'C' OR ls_delete-status = 'S'.
      MESSAGE 'Cannot delete a record linked to a created Sales Order.'
        TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    IF ls_delete-status = 'P'.
      MESSAGE 'Cannot delete an uncertain SO outcome. Reconcile the creation result first.'
        TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    IF ls_delete-status <> 'R' AND ls_delete-status <> 'V' AND
       ls_delete-status <> 'E'.
      MESSAGE 'Deletion is not available for this unknown status.'
        TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    "Legacy rows have DATA_VERSION = 0, which is permitted when no draft exists.
    "The backend checks lock, owner, reference and current draft version.
    DATA lv_answer TYPE c LENGTH 1.
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING titlebar = 'Delete APP1 draft row'
        text_question = |Delete { ls_delete-external_order_id } from APP1 history? No SAP Sales Order will be deleted.|
        text_button_1 = 'Delete' text_button_2 = 'Cancel'
        default_button = '2' display_cancel_button = abap_true
      IMPORTING answer = lv_answer
      EXCEPTIONS OTHERS = 1.
    IF sy-subrc <> 0 OR lv_answer <> '1'.
      RETURN.
    ENDIF.
    DATA(ls_selection) = VALUE ty_selection(
      batch_id = ls_delete-batch_id
      row_number = |{ ls_delete-row_number }|
      data_version = ls_delete-data_version ).
    DATA(lv_payload) = /ui2/cl_json=>serialize(
      data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
    DATA(ls_result) = request(
      iv_operation = 'DELETE' iv_payload = lv_payload ).
    CLEAR mt_pending_create_ids.
    IF mv_history = abap_true.
      history( ).
    ELSE.
      set_result( ls_result ).
    ENDIF.
    redraw( ).
    MESSAGE 'APP1 row deleted. No SAP Sales Order was changed.' TYPE 'S'.
  ENDMETHOD.

  METHOD import_new_excel.
    IF mv_history = abap_true OR mv_history_readonly = abap_true.
      RETURN.
    ENDIF.
    "Freeze autosave while inspecting edits; do not save discarded cells.
    mv_in_save = abap_true.
    TRY.
        sync_edits( ).
      CATCH cx_root INTO DATA(lx_sync).
        mv_in_save = abap_false.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = lx_sync->get_text( ).
    ENDTRY.
    mv_in_save = abap_false.
    IF confirm_discard( ) <> abap_true.
      RETURN.
    ENDIF.
    DATA(lv_old_path) = p_file.
    CLEAR p_file.
    choose_file( ).
    IF p_file IS INITIAL.
      p_file = lv_old_path.
      RETURN. "User cancelled the file chooser.
    ENDIF.
    "Upload validates XLSX structure before replacing this visible batch.
    "The previous SO/batch remains saved in SAP history.
    TRY.
        upload( ).
      CATCH cx_root INTO DATA(lx_import).
        p_file = lv_old_path.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = lx_import->get_text( ).
    ENDTRY.
    CLEAR mt_pending_create_ids.
    mv_history = abap_false.
    mv_history_readonly = abap_false.
    mv_from_upload = abap_true.
    IF mv_test_mode = abap_true.
      simulate_ready( ).
    ELSE.
      "Same safety confirmation as F8; do not create without consent.
      create_after_upload( ).
    ENDIF.
    redraw( ).
  ENDMETHOD.

  METHOD on_hotspot.
    "ALV callbacks only queue navigation; VA03 and popup run in PAI.
    IF e_column_id-fieldname <> 'ACTION' AND
       e_column_id-fieldname <> 'SALES_ORDER' AND
       e_column_id-fieldname <> 'MESSAGE'.
      RETURN.
    ENDIF.
    READ TABLE mt_rows INTO DATA(ls_clicked) INDEX es_row_no-row_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    CASE e_column_id-fieldname.
      WHEN 'ACTION'.
        IF ls_clicked-action IS INITIAL.
          RETURN.
        ENDIF.
      WHEN 'SALES_ORDER'.
        IF ls_clicked-sales_order IS INITIAL.
          RETURN.
        ENDIF.
      WHEN 'MESSAGE'.
        IF ls_clicked-message IS INITIAL.
          RETURN.
        ENDIF.
    ENDCASE.
    mv_pending_row = es_row_no-row_id.
    mv_pending_field = e_column_id-fieldname.
    cl_gui_cfw=>set_new_ok_code( new_code = 'ZPEND' ).
  ENDMETHOD.

  METHOD process_pending.
    "Persist edits when ENTER is pressed; remove dependency on toolbar.
    IF mv_auto_save_requested = abap_true.
      mv_auto_save_requested = abap_false.
      IF mv_pending_toolbar = 'ZVAL'.
        CLEAR mv_pending_toolbar.
      ENDIF.
      "Clear any click queued during an edit; user can click after save.
      CLEAR: mv_pending_row, mv_pending_field.
      mv_in_save = abap_true.
      TRY.
          save_validate( ).
        CATCH cx_root INTO DATA(lx_auto_save).
          mv_in_save = abap_false.
          show_error( lx_auto_save ).
          RETURN.
      ENDTRY.
      mv_in_save = abap_false.
      RETURN.
    ENDIF.

    "Toolbar commands run in a safe PAI round-trip.
    IF mv_pending_toolbar IS NOT INITIAL.
      DATA(lv_toolbar_action) = mv_pending_toolbar.
      CLEAR mv_pending_toolbar.
      CASE lv_toolbar_action.
               WHEN 'ZHREF'.
          IF mv_history = abap_true.
            reatp_history( ).
          ENDIF.
        WHEN 'ZIMP'.
          import_new_excel( ).
        WHEN 'ZDEL'.
          delete_selected( ).
        WHEN 'ZVAL'.
          IF mv_history = abap_false.
            mv_in_save = abap_true.
            TRY.
                save_validate( ).
              CATCH cx_root INTO DATA(lx_validate).
                mv_in_save = abap_false.
                RAISE EXCEPTION TYPE zcx_dp_so_app
                  EXPORTING iv_detail = lx_validate->get_text( ).
            ENDTRY.
            mv_in_save = abap_false.
          ENDIF.
      ENDCASE.
      RETURN.
    ENDIF.

    "Corrected valid rows still require explicit confirmation for real SO.
    IF mt_pending_create_ids IS NOT INITIAL.
      DATA(lt_corrected_rows) = mt_pending_create_ids.
      CLEAR mt_pending_create_ids.
      create_after_upload( it_only_rows = lt_corrected_rows ).
      redraw( ).
      RETURN.
    ENDIF.

    DATA(lv_row) = mv_pending_row.
    DATA(lv_field) = mv_pending_field.
    CLEAR: mv_pending_row, mv_pending_field.
    IF lv_row <= 0 OR mo_grid IS NOT BOUND.
      RETURN.
    ENDIF.
    sync_edits( ).
    IF has_pending_changes( ) = abap_true.
      MESSAGE 'Press Enter to save and validate edits first.'
        TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    READ TABLE mt_rows INTO DATA(ls_row) INDEX lv_row.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    IF lv_field = 'SALES_ORDER'.
      IF ls_row-sales_order IS INITIAL OR
         ( ls_row-status <> 'C' AND ls_row-status <> 'S' ).
        MESSAGE 'This row has no created Sales Order.'
          TYPE 'S' DISPLAY LIKE 'E'.
        RETURN.
      ENDIF.
      SET PARAMETER ID 'AUN' FIELD ls_row-sales_order.
      CALL TRANSACTION 'VA03' AND SKIP FIRST SCREEN.
      RETURN.
    ENDIF.

    IF lv_field = 'MESSAGE'.
      "The compact text may be truncated; show the complete row messages.
      details_for_row( is_selected = ls_row ).
      RETURN.
    ENDIF.

    IF lv_field = 'ACTION'.
      CASE ls_row-action.
        WHEN 'View Detail'.
          "Created green row: open standard SO details in VA03.
          IF ls_row-sales_order IS NOT INITIAL AND
             ( ls_row-status = 'C' OR ls_row-status = 'S' ).
            SET PARAMETER ID 'AUN' FIELD ls_row-sales_order.
            CALL TRANSACTION 'VA03' AND SKIP FIRST SCREEN.
          ELSE.
            details_for_row( is_selected = ls_row ).
          ENDIF.
        WHEN 'View Reason' OR 'View Result'.
          "Same popup formerly opened by selecting the row + Details.
          details_for_row( is_selected = ls_row ).
      ENDCASE.
    ENDIF.
  ENDMETHOD.

  METHOD redraw.
    apply_styles( ).
    DATA ls_layout TYPE lvc_s_layo.
    mo_grid->get_frontend_layout( IMPORTING es_layout = ls_layout ).
    ls_layout-stylefname = 'CELL_STYLES'.
    ls_layout-ctab_fname = 'CELL_COLORS'.
    ls_layout-no_toolbar = abap_false.
    ls_layout-cwidth_opt = abap_false.
    IF mv_history = abap_true.
      ls_layout-grid_title = 'SO History - Refresh reads saved confirmation (not PO date)'.
    ELSE.
      ls_layout-grid_title = |Batch { mv_batch } - Enter: validate; click Action / SO / Message|.
    ENDIF.
    mo_grid->set_frontend_layout( EXPORTING is_layout = ls_layout ).
    mo_grid->set_toolbar_interactive( ).
    mo_grid->refresh_table_display(
      EXPORTING is_stable = VALUE lvc_s_stbl( row = abap_true col = abap_true )
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot refresh ALV display.'.
    ENDIF.
    "Do not retain stale selections after switching or refreshing data.
    DATA lt_empty TYPE lvc_t_row.
    mo_grid->set_selected_rows( EXPORTING it_index_rows = lt_empty ).
  ENDMETHOD.

  METHOD refresh.
    IF mv_history = abap_true.
      history( ).
    ELSE.
      load_batch( mv_batch ).
    ENDIF.
    redraw( ).
  ENDMETHOD.

  METHOD selected.
    DATA lt_indices TYPE lvc_t_row.
    DATA lt_hidden TYPE lvc_t_fidx.
    "Never return hidden selections to CREATE when the ALV is filtered.
    mo_grid->get_filtered_entries( IMPORTING et_filtered_entries = lt_hidden ).
    mo_grid->get_selected_rows( IMPORTING et_index_rows = lt_indices ).
    LOOP AT lt_indices INTO DATA(ls_index) WHERE index > 0.
      READ TABLE lt_hidden WITH TABLE KEY table_line = ls_index-index
        TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        CONTINUE.
      ENDIF.
      READ TABLE mt_rows INTO DATA(ls_row) INDEX ls_index-index.
      IF sy-subrc = 0.
        APPEND ls_row TO rt_rows.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
    METHOD reatp_history.
    "Explicit Re-ATP: only displayed batches, FIFO by requested date, then SO.
    TYPES: BEGIN OF ty_job,
             req_date    TYPE c LENGTH 255,
             sales_order TYPE zdpso_row-sales_order,
             batch_id    TYPE zdpso_batch-batch_id,
           END OF ty_job.
    DATA lt_jobs TYPE STANDARD TABLE OF ty_job WITH EMPTY KEY.
    DATA lt_done TYPE SORTED TABLE OF zdpso_batch-batch_id WITH UNIQUE KEY table_line.
    DATA: lv_done TYPE i, lv_failed TYPE i, lv_first_error TYPE string.
    LOOP AT mt_rows INTO DATA(ls_row)
      WHERE status = 'C' AND sales_order IS NOT INITIAL.
      "Created rows carry ISO dates (YYYY-MM-DD), so text sorting is chronological.
      APPEND VALUE #( req_date = ls_row-requested_date
        sales_order = ls_row-sales_order batch_id = ls_row-batch_id ) TO lt_jobs.
    ENDLOOP.
    SORT lt_jobs BY req_date sales_order.
    LOOP AT lt_jobs INTO DATA(ls_job).
      INSERT ls_job-batch_id INTO TABLE lt_done.
      IF sy-subrc <> 0. CONTINUE. ENDIF.
      DATA(ls_selection) = VALUE ty_selection( batch_id = ls_job-batch_id ).
      DATA(lv_payload) = /ui2/cl_json=>serialize(
        data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
      TRY.
          request( iv_operation = 'REATP' iv_payload = lv_payload ).
          lv_done = lv_done + 1.
        CATCH zcx_dp_so_app INTO DATA(lx_reatp).
          lv_failed = lv_failed + 1.
          IF lv_first_error IS INITIAL.
            lv_first_error = lx_reatp->detail.
          ENDIF.
      ENDTRY.
    ENDLOOP.
    refresh( ). "history( ) calls read-only REFRESH, then redraw( ).
    IF lv_failed > 0.
      MESSAGE |Re-ATP: { lv_done } batch(es) OK, { lv_failed } failed. { lv_first_error }|
        TYPE 'S' DISPLAY LIKE 'W'.
    ELSE.
      MESSAGE |Re-ATP done for { lv_done } batch(es) in requested-date order; confirmations reloaded.| TYPE 'S'.
    ENDIF.
  ENDMETHOD.

  METHOD select_ready.
    IF mv_history = abap_true.
      RETURN.
    ENDIF.
    DATA lt_indices TYPE lvc_t_row.
    DATA lt_hidden TYPE lvc_t_fidx.
    mo_grid->get_filtered_entries( IMPORTING et_filtered_entries = lt_hidden ).
    LOOP AT mt_rows INTO DATA(ls_row).
      DATA(lv_index) = sy-tabix.
      READ TABLE lt_hidden WITH TABLE KEY table_line = lv_index
        TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        CONTINUE. "Not visible under current ALV filters.
      ENDIF.
      IF ls_row-status = 'R' OR ls_row-status = 'E'.
        APPEND VALUE #( index = lv_index ) TO lt_indices.
      ENDIF.
    ENDLOOP.
    mo_grid->set_selected_rows( EXPORTING it_index_rows = lt_indices ).
    MESSAGE |Selected { lines( lt_indices ) } visible Ready / Failed rows. Review Failed rows before retry.| TYPE 'S'.
  ENDMETHOD.


  METHOD open_batch.
    DATA(lt_selected) = selected( ).
    IF lines( lt_selected ) <> 1.
      MESSAGE 'Select exactly one history row to open its batch.' TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    load_batch( CONV string( lt_selected[ 1 ]-batch_id ) ).
    mv_from_upload = abap_false.
    mv_test_mode = abap_false.
    mv_history_readonly = abap_true.  "Display only from SO History.
    redraw( ).
  ENDMETHOD.

  METHOD details_for_row.
    "The specific clicked row, independent of ALV row selection.
    DATA(ls_selected) = is_selected.
    DATA(ls_selection) = VALUE ty_selection( batch_id = ls_selected-batch_id ).
    DATA(lv_payload) = /ui2/cl_json=>serialize(
      data = ls_selection pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
    DATA(ls_response) = request( iv_operation = 'REFRESH' iv_payload = lv_payload ).
    READ TABLE ls_response-rows INTO DATA(ls_row)
      WITH KEY row_number = CONV string( ls_selected-row_number ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Selected row was not found in the refreshed batch.'.
    ENDIF.
    DATA lt_details TYPE tt_detail.
    APPEND VALUE #( message = |External Order ID: { ls_row-external_order_id }| ) TO lt_details.
    APPEND VALUE #( message = |SO item: { ls_row-item_number }| ) TO lt_details.
    APPEND VALUE #( message = |Customer: { ls_row-customer }| ) TO lt_details.
    APPEND VALUE #( message = |Material / Plant: { ls_row-material } / { ls_row-plant }| ) TO lt_details.
    APPEND VALUE #( message = |Requested: { ls_row-quantity } { ls_row-unit } on { ls_row-requested_date }| ) TO lt_details.
    IF ls_row-message IS NOT INITIAL.
      APPEND VALUE #( message = |System message: { ls_row-message }| ) TO lt_details.
    ENDIF.
    CASE ls_row-atp_status.
      WHEN 'O'.
        APPEND VALUE #( message = 'ATP assessment: full quantity confirmed on time.' ) TO lt_details.
      WHEN 'L'.
        APPEND VALUE #( message = 'ATP assessment: full quantity confirmed after requested date.' ) TO lt_details.
      WHEN 'B'.
        APPEND VALUE #( message = 'ATP assessment: full quantity confirmed before requested date; not exact-date GREEN.' ) TO lt_details.
      WHEN 'E'.
        APPEND VALUE #( message = 'ATP simulation failed; see the system message (BAPI error or technical error).' ) TO lt_details.
      WHEN 'P'.
        APPEND VALUE #( message = 'ATP assessment: partial quantity confirmed; remainder is unconfirmed.' ) TO lt_details.
      WHEN 'N'.
        IF ls_row-sales_order IS INITIAL.
          APPEND VALUE #( message = 'ATP assessment: no quantity confirmed in simulation.' ) TO lt_details.
        ELSE.
          APPEND VALUE #( message = 'No quantity currently confirmed on the saved Sales Order.' ) TO lt_details.
        ENDIF.
      WHEN OTHERS.
        APPEND VALUE #( message = 'ATP confirmation is unavailable for this row.' ) TO lt_details.
    ENDCASE.
    IF ls_row-atp_status IS NOT INITIAL.
      APPEND VALUE #( message = |ATP status: { ls_row-atp_status }| ) TO lt_details.
      APPEND VALUE #( message = |ATP full date: { ls_row-atp_date }| ) TO lt_details.
      IF ls_row-atp_status = 'P' OR ls_row-atp_status = 'L'
         OR ls_row-atp_status = 'N' OR ls_row-atp_status = 'B'.
        APPEND VALUE #( message =
          'Review CO09/MD04 for demand and supply. ATP preview does not prove a one-to-one PO allocation.' )
          TO lt_details.
      ENDIF.
    ENDIF.
    IF ls_row-sales_order IS NOT INITIAL.
      IF ls_selected-confirmed_date IS INITIAL.
        APPEND VALUE #( message =
          'Confirmed Date: not available on the saved Sales Order.' )
          TO lt_details.
      ELSE.
        APPEND VALUE #( message =
          |Confirmed Dates (saved SO): { ls_selected-confirmed_date }| )
          TO lt_details.
      ENDIF.
      APPEND VALUE #( message =
        'Refresh reads saved VBEP schedules; a new PO does not automatically re-ATP the SO.' )
        TO lt_details.
    ENDIF.
    IF ls_row-so_quantity IS NOT INITIAL.
      APPEND VALUE #( message =
        |SO order quantity: { ls_row-so_quantity } { ls_row-atp_unit }| )
        TO lt_details.
      APPEND VALUE #( message =
        |Total confirmed quantity: { ls_row-confirmed_qty } { ls_row-atp_unit }| )
        TO lt_details.
      APPEND VALUE #( message =
        |Unconfirmed quantity: { ls_row-unconfirmed_qty } { ls_row-atp_unit }| )
        TO lt_details.
    ENDIF.
    IF ls_row-delivery_plan IS NOT INITIAL.
      "Fetch the full backend text; the ALV overview is limited to 1024 chars.
      DATA lt_plan_lines TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      SPLIT ls_row-delivery_plan AT '; ' INTO TABLE lt_plan_lines.
      LOOP AT lt_plan_lines INTO DATA(lv_plan_line).
        APPEND VALUE #( message = |Delivery plan: { lv_plan_line }| ) TO lt_details.
      ENDLOOP.
    ENDIF.
    LOOP AT ls_row-messages INTO DATA(ls_msg).
      APPEND VALUE #( msg_type = ls_msg-msg_type msg_id = ls_msg-msg_id
        msg_number = ls_msg-msg_number parameter = ls_msg-bapi_parameter
        field = ls_msg-field message = ls_msg-message ) TO lt_details.
    ENDLOOP.
    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_popup)
          CHANGING t_table = lt_details ).
      CATCH cx_salv_msg INTO DATA(lx_popup).
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = lx_popup->get_text( ).
    ENDTRY.
    lo_popup->get_columns( )->set_optimize( abap_true ).
    lo_popup->get_functions( )->set_all( abap_true ).
    lo_popup->get_display_settings( )->set_list_header(
      |Row { ls_selected-row_number } - { ls_selected-external_order_id }| ).
    lo_popup->set_screen_popup( start_column = 5 end_column = 150
      start_line = 3 end_line = 22 ).
    lo_popup->display( ).
  ENDMETHOD.

  METHOD csv_cell.
    rv_text = iv_text.
    "Prevent a message/source field from being interpreted as a formula.
    FIND REGEX '^[[:space:]]*[=+@-]' IN rv_text.
    IF sy-subrc = 0.
      rv_text = |'{ rv_text }|.
    ENDIF.
    REPLACE ALL OCCURRENCES OF '"' IN rv_text WITH '""'.
    rv_text = |"{ rv_text }"|.
  ENDMETHOD.

  METHOD export_csv.
    IF mt_rows IS INITIAL.
      MESSAGE 'No results to export.' TYPE 'S'.
      RETURN.
    ENDIF.
    DATA(lv_csv) = `BatchId,RowNumber,ExternalOrderId,Customer,Material,Quantity,Unit,RequestedDate,Plant,Status,StatusText,SalesOrder,ItemNumber,Message,SoQuantity,ConfirmedQty,UnconfirmedQty,AtpUnit,DeliveryPlan`
      && `,ATPStatus,ATPFullDate` && cl_abap_char_utilities=>cr_lf.
    LOOP AT mt_rows INTO DATA(ls_row).
      DATA(lt_cells) = VALUE string_table(
        ( CONV string( ls_row-batch_id ) ) ( CONV string( ls_row-row_number ) )
        ( CONV string( ls_row-external_order_id ) ) ( CONV string( ls_row-customer ) )
        ( CONV string( ls_row-material ) ) ( CONV string( ls_row-quantity ) )
        ( CONV string( ls_row-unit ) ) ( CONV string( ls_row-requested_date ) )
        ( CONV string( ls_row-plant ) ) ( CONV string( ls_row-status ) )
        ( CONV string( ls_row-status_text ) ) ( CONV string( ls_row-sales_order ) )
        ( CONV string( ls_row-item_number ) )
        ( CONV string( ls_row-message ) )
        ( CONV string( ls_row-so_quantity ) )
        ( CONV string( ls_row-confirmed_qty ) )
        ( CONV string( ls_row-unconfirmed_qty ) )
        ( CONV string( ls_row-atp_unit ) )
        ( CONV string( ls_row-delivery_plan ) )
        ( CONV string( ls_row-atp_status ) )
        ( CONV string( ls_row-atp_full_date ) ) ).
      DATA lv_line TYPE string.
      CLEAR lv_line.
      LOOP AT lt_cells INTO DATA(lv_cell).
        IF sy-tabix > 1.
          lv_line = lv_line && ','.
        ENDIF.
        lv_line = lv_line && csv_cell( lv_cell ).
      ENDLOOP.
      lv_csv = lv_csv && lv_line && cl_abap_char_utilities=>cr_lf.
    ENDLOOP.
    DATA(lv_content) = cl_abap_codepage=>convert_to( source = lv_csv ).
    DATA lv_bom TYPE x LENGTH 3 VALUE 'EFBBBF'.
    CONCATENATE lv_bom lv_content INTO lv_content IN BYTE MODE.
    save_binary( iv_content = lv_content iv_filename = 'APP1_Results.csv' iv_extension = 'csv' ).
    "CSV keeps zeros in the bytes, but Excel may infer numbers on opening.
    "Use Excel Data > From Text/CSV and import identifiers as Text.
  ENDMETHOD.

  METHOD save_binary.
    DATA: lv_filename TYPE string, lv_path TYPE string,
          lv_fullpath TYPE string, lv_action TYPE i,
          lt_binary TYPE solix_tab, lv_length TYPE i.
    cl_gui_frontend_services=>file_save_dialog(
      EXPORTING default_extension = iv_extension default_file_name = iv_filename
      CHANGING filename = lv_filename path = lv_path fullpath = lv_fullpath
        user_action = lv_action
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot open Save dialog.'.
    ENDIF.
    IF lv_action = cl_gui_frontend_services=>action_cancel OR lv_fullpath IS INITIAL.
      RETURN.
    ENDIF.
    CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
      EXPORTING buffer = iv_content
      IMPORTING output_length = lv_length
      TABLES binary_tab = lt_binary.
    cl_gui_frontend_services=>gui_download(
      EXPORTING filename = lv_fullpath filetype = 'BIN' bin_filesize = lv_length
      CHANGING data_tab = lt_binary
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Could not save the local file.'.
    ENDIF.
    MESSAGE |Saved { lv_fullpath }| TYPE 'S'.
  ENDMETHOD.

  METHOD zip_add.
    io_zip->add( name = iv_name content = cl_abap_codepage=>convert_to( source = iv_xml ) ).
  ENDMETHOD.


  METHOD template.
    "Reviewed two-sheet XLSX: Upload (blank) and HuongDan (Vietnamese guide).
    "Generated from App1_Sales_Order_Template.xlsx, not a renamed CSV.
    DATA(lv_base64) =
      `UEsDBBQAAAAIAGJTZl2e9eHF3gAAALIBAAAPAAAAeGwvd29ya2Jvb2sueG1stdDNTsMwEATgV7H2Tpzmh6ZR3V56gCsSD+DG68SqvRvZDuTxEQW1iBMXbqM5jD7N/rgGL94wJsekYFOUIJAGNo5GBUu2Dx0cD/u1`
      && `f+d4OTNfxBo8pX5VMOU891KmYcKgU8Ez0hq85Rh0TgXHUaY5ojZpQszBy6osH2XQjuBz79qmWxKkAyp4nT1rA+LaPRsFGxCxd0bBS2e3XWPqZte2tjFnC9+S+BcJW+sGPPGwBKT8RYnodXZMaXJzAiF/W54WpvGk`
      && `6YemumlavR3qLVrd7OpGV/U/aOT9JHn///ABUEsDBBQAAAAIAGJTZl1RGmgXhAIAAHMWAAANAAAAeGwvc3R5bGVzLnhtbO1YS2+jMBD+K8j3hFceq6q0m6ZraS+9tIe9OmCIpbGNjNOF/voVGAikpZtsttpQLRdm`
      && `RjPfPGyPrbm+zTlYz1RlTIoAuVMHWVSEMmIiCdBOx5Mv6PbmOr/KdAH0cUuptnIOIrvKA7TVOr2y7SzcUk6yqUypyDnEUnGis6lUiZ2lipIoK8042J7jLGxOmEAlothxzHVmhXIndIBmHaFlft+jAHmOgywDuZYR`
      && `DdBXZNkDmm5f05k6pfGQttfXLoqimHA+iaJhE//AQaVpt6mUVrEU+5zmqBFVJXyxngkEyHUbD4RTI1oTBUzLBq+xGLQMJUhlqWQTIIy9me/Nlq8wV4oRGELcGO33gc13HvDiLWB36S/m9+cBe+cB14RZMwbQrtnC`
      && `rBkDKP8p0ZoqgRmAVdNPRUoDJKSgLWKt/FujRJHC9eYn22USWGTiStYD+do9+7+EjzGe3d99HP63FXbw8gPj9/ECr97Hr4lqJ2ykiqhq94KL9sKSAhprs7cUS7Y1qWVqiI3UWnJDR4wkUhCoPTcQLVl5CynAY9lX`
      && `f8QHLvO403eqBihakgHUpIGqGeOoC9m46KB7/p/C5/HezzCAewQASVMoHnZ8QxWummllVkmxFF2OAey5uwqs4i8ghIpfAUsEp/tlI42gvFE1C8veE1KhqWrWJ4+PjN0bW+zldfo/9nNi30rFXqTQ3ehPyKd+KY30`
      && `FPSid/5RG6mfkKMtoXsJJfRGXULvEkr49kH2R1JCd9TReyOOfgQXwE9F0ieaG/BjEvE/SyKzT5jIbNSJdM7IfHyJ1OOoyz7uJzdaZ7Tvb2fs+djtuKA3nDgYTbRyq5yvBeihDB76A4LuICKr2P34+OYXUEsDBBQA`
      && `AAAIAGJTZl36XAFZAwMAANoNAAATAAAAeGwvdGhlbWUvdGhlbWUxLnhtbL1X23KbMBT8FUbvDTdz84RkEsduH9Jpp8kPyCBAjRAeSY6dv+8gbgKM4zR27AdLYs/ZReewwte3+5xor4hxXNAQmFcG0BCNihjTNARb`
      && `kXzzwe3NNZyLDOVIozBHIVhkUHz//Qy0fU4on8MQZEJs5rrOowzlkF8VG0T3OUkKlkPBrwqW6jGDO0zTnOiWYbh6DjEFbd4lQTmigpcLEWFP0QGy8lr8YpY//I0vCNNeIQnBDtO42D2jvQAagVwsCAuBIT9A02+u`
      && `9TaKiIlgJXAlP01gHRG/WDKQpes20lha/szsGCSCiDFw6ZffLqNEwChCtJajgk3HNXyrASuoangge+CZ9iBAYbDHDIF7b836ARJVDWfjG10FywenHyBR1dAZBdwZ1n1g9wMkqhq6o4DZ8s6zlv0AicoIpi9juOv5`
      && `vtvAW0xSkB8H8YHrGt5Dg+9gutJqVQIqeo33K0lwhGTf5fBvwVYFFbLKUGCqibcNSmBUNigkeM2w9ojTTEgeOEfwHUDEjwL0AWeO6bsCjlAfIW3pOgZd3Qy5NbmYfCQTTMiTeCPokUtxvCA4XmFC5ERGtaXYZAvC`
      && `GsIeMGWwG/M6Vcq1TcFDYIDJXNJBMBXVmus1Tz2ck23+s4jrpjdbO4BzDkV3wXAUn2gZ5CzlqoYSd7IOz57Q0dENddgn6pB3crIQ3/ywkOCoEF0pD8FUg+Up4cxqu+URJCguC1Yn6JX1LCUOZlN3ZH12a08oMc9g`
      && `jJq8xpSSqWbruvAMRVakeP5hJUEwIaTcqksUWR/bAaH9mbYr+b3m7v7LLDaMiwfIswonL7XnK1VoAsP5Ahqr3JnL0ejDPURJgiIxsdJNH7mosxy8/Fl0OSm2ArGnLN5pa7Jlf2AcAsczHQNoMeaiKYAWY9a1z/j9`
      && `oluHZJPB2sl7D22Fl+OWUxEr5Qyl9+e14nW6Ostx9X7UwLWm7NabfhIvcD4Gyrmk+Efgf9RTK6s897Gp6lDlTRqtPSHPvpDRdl35dYY6bNnSY5vXMTkb/IFqVm7+AVBLAwQUAAAACABiU2ZdDR656GUAAABzAAAA`
      && `FAAAAHhsL3NoYXJlZFN0cmluZ3MueG1sBcFRCsMgDADQq0j+Z9w+xpDankXatAomFpMNj7/3lm1ycz8aWrskePoAjmTvR5UrwdfOxwe2dZlR1dzkJhpngmJ2R0TdC3FW32+Sye3sg7Op7+NCvQflQwuRccNXCG/k`
      && `XAUcrn9QSwMEFAAAAAgAYlNmXUTObAIaJgAAkWEBABgAAAB4bC93b3Jrc2hlZXRzL3NoZWV0MS54bWyd3V+PHteVXvGvQvA+lkSK/wzLg8nZ45MBZhBngiTXtNSSiKFIhWxbmnz6oKja9vvs+kFp58qsxfecXmUK`
      && `WFCLfPi7f/j5h7eP/nL34eOb9+++evzFbz5//Oju3dfvv3nz7ruvHv/5/tv/9PLxP/z+dz//9qf3H/794/d3d/ePfv7h7buPv/35q8ff39//+NvPPvv49fd3P7z++Jv3P969+/mHt9++//DD6/uPv3n/4bvPPv74`
      && `4e71N5+O/fD2syeff/78sx9ev3n3+LjwE/3jh+OH96//tN6/ff/h0Yfv/vTV4z/84YsXT58/q8ePPvv97z6LD3764f98c/fTx3h69PH79z/tD2+++Zc37+4+fvX488ePDt0/vX//78dP//M3BzpO/Pj63d2j//jv`
      && `P759c//V4y8eP7p//+O/3H17v+7evv3q8T8+efzo9df3b/5y98fX7+6+evyn9/f37384fv7xo4/3r+/vvnr87Yf3/+fuXYgdXyCf/ub2h0//V/zxw6Nv7r59/ee39//2/qf/cvfmu++PL/7s0y0///br928/Hfj6`
      && `/dtHP7w5fgkeP/rh9c+f/venN9/cf//V4yfPHz/6/s0339y9+/RqX//54/37H/7XLz/3xd+u+eX4k/P4k78e/+LvOf70PP70b1/9yd9x/Mvz+Jd/++pf/h3Hn53Hn/3/ffXn5/Hnf/vqT/+O4y/O4y/+juOf/e1X`
      && `8NMveb2+f308fHj/06MPnz50/Go/fdKH//rr/+mfx6+Pz/zjF48fffz0zvdfPf54/+HTz/zl9//08/3dh3ev3/7XD9/cffjnb46v9Jdfvt5fT/5nn1yfvtLdBx1ZPvKvr+/vPrx5/VZHykf+259fv7t/c/8fOvJP`
      && `PvJvd//7z3cf7+++qdf3dzr3B5/749vX7+71+e3P/493b/Ljn336Bbn5dTn+qbr/6vGTZ7/26/Lk0+VfPOl/Tj79Xy64BOuET2/hP53wy1v4Bx3fAS8v8PQhL/D00xXPwx9sgdUv7GXI/8K++DzkcXjfsov6lw9R`
      && `/xLqYAusvoT6l1LH4f3lr6k/e4j6M6iDLbB6BvVnUsfh/ezX1J8/RP051MEWWD2H+nOp4/B+/mvqLx6i/gLqYAusXkD9hdRxeL/4NfWXD1F/CXWwBVYvof5S6ji8X/6a+quHqL+COtgCq1dQfyV1HN6vfk39OP//`
      && `dj8+dZEXXIJ1wvQ/4XgBnd8Br6/wxYNe4Qu9AuASrBOOV/iCr4DzO+D1FR4U2eNT11cAXIJ1wvEKT/gKOL8DXl/hQZk9PnV9BYVWsE44XoGt1fkd8PoKD8rt8anrKyi4gnXC8Qpsrs7vgNdXeFB2j09dX0HhFawT`
      && `jldge3V+B7y+woPye3zq+goKsGCdcLwCG6zzO+D1FR6U4eNT11dQiAXrhOMV2GKd3wGvr/CgHB+fur6CgixYJxyvwCbr/A54fYUHZfn41PUVFGbBOuF4BbZZ53fA6797PajOx6curyC4BOuE+QonHK+g8zvg9RUe`
      && `VOfjU9dXUJ0F64TjFVhnnd8Br6/wsH8FVp0Fl2CdcLwC66zzO+D1FR5U5+NT11dQnQXrhOMVWGed3wGvr/CgOh+fur6C6ixYJxyvwDrr/A54fYUH1fn42esrqM6CdcLxCqyzzu+A11d4UJ2PT11fQXUWrBOOV2Cd`
      && `dX4HvL7Cg+p8fOr6CqqzYJ1wvALrrPM74PUVHlTn41PXV1CdBeuE4xVYZ53fAa+v8KA6H5+6voLqLFgnHK/AOuv8Dnj9xuKD6nx86vIKgkuwTji+u8g66/wOeH2FB9X5+NT1FVRnwTrheAXWWed3wOsrPKjOx6eu`
      && `r6A6C9YJxyuwzjq/A15f4WHfoub3qPlNan6Xmt+m9vep+Y3qX63z0wfV+fjU9RVUZ8E64XgF1lnnd8DrKzyozsenrq+gOgvWCccrsM46vwNeX+FBdT4+dX0F1VmwTjhegXXW+R3w+goPqvPxqesrqM6CdcLxCqyz`
      && `zu+A11d4UJ2PT11fQXUWrBOOV2CddX4HvL7Cg+p8fOr6CqqzYJ1wvALrrPM74PW/nT2ozsenLq8guATrhOM/oLHOOr8DXl8hTH+p4Is0BVyCdcJXaXpG+Is0xfkd8Gr65Nb0iUwBl2CdcJg+oSnO74BX06e3pk9l`
      && `CrgE64TD9ClNcX4HvJp+eWv6pUwBl2CdcJh+SVOc3wGvps9uTZ/JFHAJ1gmH6TOa4vwOeDV9fmv6XKaAS7BOOEyf0xTnd8Cr6Ytb0xcyBVyCdcJh+oKmOL8DXk1f3pq+lCngEqwTDtOXNMX5HfBq+urW9JVMAZdg`
      && `nXCYvqIpzu+A19898fmN6bPPYSq4BOuEaXrCYarzO+DVNH4/hxoluATrhMOUjdL5HfBqetuoZ2qU4BKsEw5TNkrnd8Cr6W2jnqlRgkuwTjhM2Sid3wGvpreNeqZGCS7BOuEwZaN0fge8mt426pkaJbgE64TDlI3S`
      && `+R3wanrbqGdqlOASrBMOUzZK53fAq+lto56pUYJLsE44TNkond8Br6a3jXqmRgkuwTrhMGWjdH4HvJreNuqZGiW4BOuEw5SN0vkd8Prb5G4b9VyNElyCdcI0PeEw1fkd8Goav3FPjRJcgnXCYcpG6fwOeDW9bdRz`
      && `NUpwCdYJhykbpfM74NX0tlHP1SjBJVgnHKZslM7vgFfT20Y9V6MEl2CdcJiyUTq/A15Nbxv1XI0SXIJ1wmHKRun8Dng1vW3UczVKcAnWCYcpG6XzO+DV9LZRz9UowSVYJxymbJTO74BX09tGPVejBJdgnXCYslE6`
      && `vwNeTW8b9VyNElyCdcJhykbp/A54/f3Qt416oUYJLsE6YZqecJjq/A54NY3foa1GCS7BOuEwZaN0fge8mt426oUaJbgE64TDlI3S+R3wanrbqBdqlOASrBMOUzZK53fAq+lto16oUYJLsE44TNkond8Br6a3jXqh`
      && `RgkuwTrhMGWjdH4HvJreNuqFGiW4BOuEw5SN0vkd8Gp626gXapTgEqwTDlM2Sud3wKvpbaNeqFGCS7BOOEzZKJ3fAa+mt416oUYJLsE64TBlo3R+B7z+wZfbRr1UowSXYJ0wTU84THV+B7yaxh/FUaMEl2CdcJiy`
      && `UTq/A15Nbxv1Uo0SXIJ1wmHKRun8Dng1vW3USzVKcAnWCYcpG6XzO+DV9LZRL9UowSVYJxymbJTO74BX09tGvVSjBJdgnXCYslE6vwNeTW8b9VKNElyCdcJhykbp/A54Nb1t1Es1SnAJ1gmHKRul8zvg1fS2US/V`
      && `KMElWCccpmyUzu+AV9PbRr1UowSXYJ1wmLJROr8DXv+E422jXqlRgkuwTpimJxymOr8DXk3jz1yqUYJLsE44TNkond8Br6a3jXqlRgkuwTrhMGWjdH4HvJreNuqVGiW4BOuEw5SN0vkd8Gp626hXapTgEqwTDlM2`
      && `Sud3wKvpbaNeqVGCS7BOOEzZKJ3fAa+mt416pUYJLsE64TBlo3R+B7ya3jbqlRoluATrhMOUjdL5HfBqetuoV2qU4BKsEw5TNkrnd8Cr6W2jXqlRgkuwTjhM2Sid3wHxR9lvI3U8XV1JF2k1Td2mw5dX7KQwzj9k`
      && `r1qRLtJqOo1ZLF6xk8L4NlrHk4yVLdJqOo1ZLl6xk8L4Nl7Hk4yVL9JqOo1ZMF6xk8L4NmLHk4yVMdJqOo1ZMl6xk8L4NmbHk4yVM9JqOo1ZNF6xk8L4NmrHk4yVNdJqOo1ZNl6xk8L4Nm7Hk4yVN9JqOo1ZOF6x`
      && `k8L4NnLHk4yVOdJqOo1ZOl6xk8L4NnbHk4yVO9JqOo1ZPF6xk2L7JJp3DqUMY9FFWk2HcW+1DGNdsZPCOFdZ2DzRRVpNp7Gbpyt2UhhH884ZlGnM5olW02ns5umKnRTG0bxz9WQas3mi1XQau3m6YieFcTTvHDmZ`
      && `xmyeaDWdxm6erthJYRzNOzdNpjGbJ1pNp7Gbpyt2UhhH884Jk2nM5olW02ns5umKnRTG0bxzsWQas3mi1XQau3m6YieFcTTvHCiZxmyeaDWdxm6erthJYRzNO/dIpjGbJ1pNp7Gbpyt2UoxlRfPO+ZFhLLpIq+kw`
      && `7gWUYawrdlIY54wXmye6SKvpNHbzdMVOCuNo3jkuMo3ZPNFqOo3dPF2xk8I4mnduiUxjNk+0mk5jN09X7KQwjuad0yHTmM0TrabT2M3TFTspjKN551LINGbzRKvpNHbzdMVOCuNo3jkMMo3ZPNFqOo3dPF2xk8I4`
      && `mnfugExjNk+0mk5jN09X7KQwjuadsx/TmM0TrabT2M3TFTspjKN558rHNGbzRKvpNHbzdMVOinXFaN456jGMRRdpNR3GvSsyjHXFTgrj3H1k80QXaTWdxm6erthJYRzNOyc7pjGbJ1pNp7Gbpyt2UhhH886FjmnM`
      && `5olW02ns5umKnRTG0bxzkGMas3mi1XQau3m6YieFcTTv3N+YxmyeaDWdxm6erthJYRzNO+c2pjGbJ1pNp7Gbpyt2UhhH8851jWnM5olW02ns5umKnRTG0bxzTGMas3mi1XQau3m6YieFcTTv3M6YxmyeaDWdxm6e`
      && `rthJMccbzTunMoax6CKtpsO41zqGsa7YSWGcQ8FsHic7SKvpNHbzONuRFMbRPC53kC7SajqN3TzOdySFcTSPCx6ki7SaTmM3jzMeSWEczeOSB+kirabT2M3jnEdSGEfzuOhBukir6TR28zjrkRTG0Twue5Au0mo6`
      && `jd08znskhXE0jwsfpIu0mk5jN48zH0lhHM3j0gfpIq2m09jN49xHUhhH87j4QbpIq+k0dvM4+5H0ahzDH8cTjDn9QVpNh7HXP3jFTgrjXJZn8zgBQlpNp7GbxxmQpDCO5nEJhHSRVtNp7OZxDiQpjKN5XAQhXaTV`
      && `dBq7eZwFSQrjaB6XQUgXaTWdxm4e50GSwjiax4UQ0kVaTaexm8eZkKQwjuZxKYR0kVbTaezmcS4kKYyjeVwMIV2k1XQau3mcDUkK42gel0NIF2k1ncZuHudDksI4mscFEdJFWk2nsZvHGZGkV+MYEjmeYMwpEdJq`
      && `Ooy9JsIrdlIY519FwuZxUoS0mk5jN4+zIklhHM3jsgjpIq2m09jN47xIUhhH87gwQrpIq+k0dvM4M5IUxtE8Lo2QLtJqOo3dPM6NJIVxNI+LI6SLtJpOYzePsyNJYRzN4/II6SKtptPYzeP8SFIYR/O4QEK6SKvp`
      && `NHbzOEOSFMbRPC6RkC7SajqN3TzOkSSFcTSPiySki7SaTmM3j7MkSa/GMUxyPMGY0ySk1XQYe52EV+ykMM6/u4rN40QJaTWdxm4eZ0qSwjiax6US0kVaTaexm8e5kqQwjuZxsYR0kVbTaezmcbYkKYyjeVwuIV2k`
      && `1XQau3mcL0kK42geF0xIF2k1ncZuHmdMksI4msclE9JFWk2nsZvHOZOkMI7mcdGEdJFW02ns5nHWJCmMo3lcNiFdpNV0Grt5nDdJCuNoHhdOSBdpNZ3Gbh5nTpJejWPo5HiCMadOSKvpMPbaCa/YSWGcf9khm8fJ`
      && `E9JqOo3dPM6eJIVxNI/LJ6SLtJpOYzeP8ydJYRzN4wIK6SKtptPYzeMMSlIYR/O4hEK6SKvpNHbzOIeSFMbRPC6ikC7SajqN3TzOoiSFcTSPyyiki7SaTmM3j/MoSWEczeNCCukirabT2M3jTEpSGEfzuJRCukir`
      && `6TR28ziXkhTG0TwuppAu0mo6jd08zqYkvRrHcMrxBGNOp5BW02Hs9RResZPCOP92XDaPEyqk1XQau3mcUUkK42gel1RIF2k1ncZuHudUksI4msdFFdJFWk2nsZvHWZWkMI7mcVmFdJFW02ns5nFeJSmMo3lcWCFd`
      && `pNV0Grt5nFlJCuNoHpdWSBdpNZ3Gbh7nVpLCOJrHxRXSRVpNp7Gbx9mVpDCO5nF5hXSRVtNp7OZxfiUpjKN5XGAhXaTVdBq7eZxhSXoxfhI7LMfT1Zh0kVbTNG46jHnFTgrj/OvU1TzSRVpNpzGbxyt2UhjfNu94`
      && `krGaR1pNpzGbxyt2UhjfNu94krGaR1pNpzGbxyt2UhjfNu94krGaR1pNpzGbxyt2UhjfNu94krGaR1pNpzGbxyt2UhjfNu94krGaR1pNpzGbxyt2UhjfNu94krGaR1pNpzGbxyt2UhjfNu94krGaR1pNpzGbxyt2`
      && `UhjfNu94krGaR1pNpzGbxyt20qtx7LAcTzDmDgtpNR3G3mHhFTspjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3nc`
      && `YUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJejWOHZbjCcbcYSGtpsPYOyy8YieFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3j`
      && `DktSGEfzuMNCukir6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5LUhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJ`
      && `r8axw3I8wZg7LKTVdBh7h4VX7KQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJ`
      && `CuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyXp1Th2WI4nGHOHhbSaDmPvsPCKnRTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5L`
      && `UhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCS9GscOy/EEY+6wkFbTYewdFl6x`
      && `k8I4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJCuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyUpjKN53GEhXaTVdBq7edxhSQrj`
      && `aB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cdlqRX49hhOZ5gzB0W0mo6jL3Dwit2UhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPYzeMOS1IY`
      && `R/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfzuMNCukir6TR287jDkvRqHDssxxOMucNCWk2HsXdYeMVOCuNoHndYSBdpNZ3Gbh53WJLC`
      && `OJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyUpjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ge`
      && `d1hIF2k1ncZuHndYkl6NY4fleIIxd1hIq+kw9g4Lr9hJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfz`
      && `uMNCukir6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5L0qtx7LAcTzDmDgtpNR3G3mHhFTspjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjia`
      && `xx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJejF+Gjss`
      && `x9PVmHSRVtM0bjqMecVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbz`
      && `eMVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbzeMVOCuPb5h1PMlbzSKvpNGbzeMVOejWOHZbjCcbcYSGtpsPYOyy8YieFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfzuMNCukir`
      && `6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5LUhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJr8axw3I8wZg7LKTV`
      && `dBh7h4VX7KQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJCuNoHndYSBdpNZ3G`
      && `bh53WJLCOJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyXp1Th2WI4nGHOHhbSaDmPvsPCKnRTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5LUhhH87jDQrpIq+k0`
      && `dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCS9GscOy/EEY+6wkFbTYewdFl6xk8I4mscdFtJFWk2n`
      && `sZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJCuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyUpjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4e`
      && `d1iSwjiaxx0W0kVaTaexm8cdlqRX49hhOZ5gzB0W0mo6jL3Dwit2UhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbz`
      && `uMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfzuMNCukir6TR287jDkvRqHDssxxOMucNCWk2HsXdYeMVOCuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gb`
      && `xx2WpDCO5nGHhXSRVtNp7OZxhyUpjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ged1hIF2k1ncZuHndY`
      && `kl6NY4fleIIxd1hIq+kw9g4Lr9hJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfzuMNCukir6TR287jD`
      && `khTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5L0qtx7LAcTzDmDgtpNR3G3mHhFTspjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cd`
      && `lqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJejWOHZbjCcbcYSGtpsPYOyy8`
      && `YieFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfzuMNCukir6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5LUhhH87jDQrpIq+k0dvO4w5IU`
      && `xtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJL8Zfxg7L8XQ1Jl2k1TSNmw5jXrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6`
      && `jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTwvi2eceTjNU80mo6jdk8XrGTXo1jh+V4gjF3WEir6TD2Dguv2ElhHM3j`
      && `DgvpIq2m09jN4w5LUhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyk`
      && `i7SaTmM3jzssSWEczeMOC+kirabT2M3jDkvSq3HssBxPMOYOC2k1HcbeYeEVOymMo3ncYSFdpNV0Grt53GFJCuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyUpjKN53GEh`
      && `XaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUl6NY4dluMJxtxhIa2mw9g7LLxiJ4VxNI87LKSLtJpOYzePOyxJYRzN4w4L`
      && `6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDktSGEfzuMNCukir6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0`
      && `mk5jN487LEmvxrHDcjzBmDsspNV0GHuHhVfspDCO5nGHhXSRVtNp7OZxhyUpjKN53GEhXaTVdBq7edxhSQrjaB53WEgXaTWdxm4ed1iSwjiaxx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k`
      && `1XQau3ncYUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJenVOHZYjicYc4eFtJoOY++w8IqdFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+ki`
      && `rabT2M3jDktSGEfzuMNCukir6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m09jN4w5LUhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJL0axw7L8QRj7rCQ`
      && `VtNh7B0WXrGTwjiaxx0W0kVaTaexm8cdlqQwjuZxh4V0kVbTaezmcYclKYyjedxhIV2k1XQau3ncYUkK42ged1hIF2k1ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0`
      && `Grt53GFJCuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gbxx2WpFfj2GE5nmDMHRbSajqMvcPCK3ZSGEfzuMNCukir6TR287jDkhTG0TzusJAu0mo6jd087rAkhXE0jzsspIu0mk5jN487LElhHM3jDgvpIq2m`
      && `09jN4w5LUhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPYzeMOS1IYR/O4w0K6SKvpNHbzuMOS9GocOyzHE4y5w0JaTYexd1h4xU4K42ged1hIF2k1`
      && `ncZuHndYksI4mscdFtJFWk2nsZvHHZakMI7mcYeFdJFW02ns5nGHJSmMo3ncYSFdpNV0Grt53GFJCuNoHndYSBdpNZ3Gbh53WJLCOJrHHRbSRVpNp7Gbxx2WpDCO5nGHhXSRVtNp7OZxhyUpjKN53GEhXaTVdBq7`
      && `edxhSQrjaB53WEgXaTWdxm4ed1iSXo1jh+V4gjF3WEir6TD2Dguv2ElhHM3jDgvpIq2m09jN4w5LUhhH87jDQrpIq+k0dvO4w5IUxtE87rCQLtJqOo3dPO6wJIVxNI87LKSLtJpOYzePOyxJYRzN4w4L6SKtptPY`
      && `zeMOS1IYR/O4w0K6SKvpNHbzuMOSFMbRPO6wkC7SajqN3TzusCSFcTSPOyyki7SaTmM3jzssSWEczeMOC+kirabT2M3jDkvSi/Gz2GE5nq7GpIu0mqZx02HMK3ZSGN8273iS8Rc0VvOaTmM2j1fspG382c+//fj9`
      && `3d19vb5/fXz2x9ff3f3r6w/fvXn38dHbu2/vv3r8+W9ePH704c133/eP79//+OlHzx4/+tP7+/v3P/TT93evv7n7cDw9ffzo2/fv7//68MsX/On9h3//9MV+/38BUEsDBBQAAAAIAGNTZl0gfYH78w0AAFY6AAAY`
      && `AAAAeGwvd29ya3NoZWV0cy9zaGVldDIueG1snVtbb9tGFv4rB3rYJ1kWdbPM1Cls8ZKgsa2N3WywLwuaokXCFOlQlGM9FnkIiiLYNYqiyAaLxmsE3U0bJG1aBBWxyAMD/w/+k8WZISXSPFTovNjSN3OGnPPNnNuM`
      && `Pvv8dGTDieGNLdfZqAi1egUMR3cHljPcqEz8w5Vu5fObn52KD13vaGwahg+nI9sZi6cbFdP3j8XV1bFuGiNtXHOPDed0ZB+63kjzxzXXG66Ojz1DGzCxkb3aqNc7qyPNcio4IEP7Hn70tYOea7seeMODjYqirLW6`
      && `nfWtCqze/Gw105F9vGcZD8eZbzA23YeqZw3uWI4x3qjUK4Cve+C6R9h8e8Cg1GjZIRT2xn0PBsahNrH9u+7DW4Y1NP2NitBmcqei7tpMQHdtGFmoqQqMtFP2/6E18M2NSqNTAdMaDAyHPU6fjH139BfeJiyG4eKN`
      && `WLwxFxeuI96MxZuLpzeuId6KxVuLp7euId6Oxduf9vROLN5ZPL15DfG1WHztGuKrCwYZ5ZLma/jFcx+Cxzoh2412Ijznny1VHftsChUYM8JW59gWgfUITCIwmcAUAlPT2Cp75dSbo979jUqzsezNG2wEXGD+RmXs`
      && `e6zp5Oaty9dR8M8dFaRo9nIHdm5Fs5/7sLd5R96D3buSfBcfd8KVt5hyPFg7M2cKlChQpkCFAtUMmJt4M554a9nEm/MhMhPvmVHwNThmNHt1DIMoeA22FQWPJxAFPwA3cl8e2642qMJBNHvtw4ezaPbjBAbhr84Q`
      && `GjXYY31uTVxnKGkODMI/nCF2Ch6xv090OAmfg25GwX81OAlf4UNe4Oo1wYyCJ1qN1GyT0iwFShQoU6BCgWpzqWZbZTTbojWrWqhNZziZhi8d8PFPosk18K3w5YQp6CumHx/1A34U/AJ6FDz1a7AfBWcWfDjToF2v`
      && `x+pO8VOFQ8s2oHZqj0/hyAx/c4bwYBKeQxu2ra0afMEhTofOPrNn6LS+W5S+KVCiQJkCFQpUW0v13S5jfNqE8SGwHoFJBCYTmEJgahrLvXmnzErp8Ml3r6wUoQa98Fw3k23oR8FPyJd3+SYK/uUMScYWY6WmTIES`
      && `BcoUqFCgmgFz814rw9gaG+LqBtlfOj9aZovZoINJFDzVKbEeLZZRL+63B5Mp+NHsNTmINB8kpTACUwhMTWM5bXW5tjpLXVSXK3z9yhzkU9/wHM3e9QaGd3tAKq1AtBe+JZVV0H07vIAPZ5fnDhyg1XKGbvjcquKy`
      && `jC1Ssw1H4f+YuRJhc+WvVaivrFfhb1CDVVi5MW9MnIUde4DXYLrR7J0O4yg4w0WPxmkUXnAXwb71mFoMD9k5d2GExhD2dsExrSj4agKWb4yYdTvXmSTvtrcLnhW+dIakdZMW80wRSoEKBaoZMMfpOue03VnG6XqB`
      && `941nS5JZJFNAZkF3JPMI1WWCGT53hrC32U9zKdTndNXgwz+i2TsfjqwoeDSBfeOU+fvgEQyZM0PaoB6zGrOQDHtsRrMLHBI39YWOzP0AXhQ8Rf9jujDWbGMMmmdoIPXrAqyC1Od/kPzYgx1EwTe4UmbvHJrJxSRT`
      && `TFKgQoFqBswxKdTLUIm9yF2j+YZnaTbJZZFQEZmFD8HNEs1e+eBfvslR2V1KZQ3uzSVjtvTwbSboO7Y1x+f8ICucM9cbJpTppuY4hg1Sv5qh7MNZeO6YMIhmLyZwGr6lozopNat08E+hComqWTTPoFCKQYHeKn+e`
      && `aI5v+VOawQKhQgYL+u/hHrLZJmExmeHCl47lY9j3oxbHeU74fFoFOwqeOWCiHa5nrG9sS9lu9LlPOzbDfzs1uJfE1416YmqFRq19IyEr9oBH4X9GPCLlZv4EOTS1aUwgGwz01OZ2hmb4c8GWTE00TSqFKiSqZtE8`
      && `qY0yXhN7UTvmrvFgYox9YyBpvkEzWyBZyGxB/51h+HwKUwzsdeb2hpbmcgXOdwuP6Z7p4LDO6NQeO8yJWeB7yMjeZr8GEvOF4W9xN/lUN2zW+ZHDwvhvYDqdTldGo5XBoJowrZuTKPjegtvoDcPfwePUmZdvoFFv`
      && `dFYEYUVo1GAfiebjztOxIxOXVnjBUwgzmp0Xkb2Ye5psClVIVM2iebKTZLa7lOyCbLaP9osmuSj/LSK5oP8O30HMHqJbQ0N6PoITCzb7fSFD6DwJi3fdKPwNGy74znPM8DmMwvNpgaLJvJZEFRJVs2he0a1Su6pF`
      && `r3U0WbSeCwS4KmhVF4jEqsYoL2WmfCuavXeGsOmYGZuYeL7qYlX3ezVuW2Nvh2HoljY2OBjvmk2bhdW+dRLj6BP9KHiH9vcxSxQwBPrOwnLFxTFHubHWzfCVYy78MXO6wSPwvSg4m1dB7Gj2Yrp4bgHdCx2k6aZQ`
      && `hUTVLJqnu1Rqjb3yhT0quaZAiQJlClQoUM2A+RmUSrGFghy7UYMv0H6OwPc0TjTzvTrzeOjdUkTSK5vMuElUIlGZRBUSVbNoXhlrpZSxRhuxfU9bLEgRtrfrzerCSqUizCoLNZ442NvSAUvFINQA5dNbEj0KBiLv`
      && `RdgcDCzfch3N5r3/NPRvsMeMwT2EbUMbTzyDrkGl3jatYAqVSFQmUYVE1SyaV3C3lB/q0gpO4jAxFayjJr9m1mVhg/o98M3w5yvh2RdqDXai2XssEIYXmSW6tXt/Xr/ImaUqt10mWp14qK3d+zcgiWsTN/+WWUIW`
      && `Pm7t3i8go0uSQaESicokqpComkXzZKyXIqMoA2Y1BFzXfNtHwbeLkMvlGTHo5uUbXNRR8KMYu5zwLejhr07iPXwMr57qKUY/nGlz0mqAqZkTBU8tTImepqg4WhQrUr4rHc1lfBbjd2+/gBYqre2RqESiMokqJKpm`
      && `0fyBS72MEcJeFC0sXjq6YpNxhVqjY9fz47KAhev0VZIYeVHwrQX3NNsaaL4Re/exhp1m/4OD8NzFjfA9rnLUPBO9gTvkMVM0OuUkEI/LU7iD5qP4GKybGDfQxz118ryHQiUSlUlUIVE1i+aVX+qgDnvlHDoF9ihQ`
      && `okCZAhUKVDNgfgaNUsunQTv0ZirbJauEbAHNW3h5kKZ18YS0PihUIlGZRBUSVbNoXimlDvMaS0/z0LonBmWehLBSD9tEo2j20yQ2ffxECjtZ8VkR7pNfdLSP76vcs88DcJbFzosC1XSYwLYQKpwnliy0SheWeMB8`
      && `UJhYbqVmlCaBPPIjUZlEFRJVs2iehFapo2Qecbc/oU5fILqsHNwrkFlWdpQKZJYVuuQCmY/WUZQCwcKcXC0QyOWWeX5KJTPYOmYnc1l+7m9u9+/IK3u7K/W6QNNDSwp1QaAlegUSUn9lf2+/6DlSLIWW3t+o8LtA`
      && `JzeFBs1L3FnIdG51ms0uTUfcv5F7J/pt1CKBfu8jbHRKsdH5ZDY612aj80lsdCg2SOXKSd/SZHSuS0bnE8kodSCLvT5GBrkKtwokl5FBS0j9lc39/gr9GCkWusJFo06TsXZNMtauS8baJ5JRKonEXpQzv6VZscfO`
      && `bpKrR6MnUfDM4iGPUGdOuFGvZWUai3NSno1kZOYxgm+GL0f8AgrcxradyejA8Ao8NpkhkqhEojKJKiSqZtG8ptdLLft1KhomwB4FShQoU6BCgWoGzF/iKpVMYS8qGm5lylvzUwbMnzjzLIAjeUwNmb5rRaESicok`
      && `qpComkXzWhBKaaHgbO3O5ZtJ6l5UDTAefuJwiAe8LOtkN67CV7oJ+8bYh7sTPAhjqfpCh5m7Vpv7/JjajoJvdBNOcQuxvN+Z67q2GIvXEpIdV3DBjToJ65GoRKIyiSokqmbRvNZLZWLYizwSYaUqzC9Y7l1N7v2x`
      && `68h3DW3sOrAK28Z4rA2NapLPp5KDbFaf3BecnU+xdn5upVjBa3GzF3hYOrvg1iuuxLPU5UrknRRuFgWyAirIa5wkKpGoTKIKiapZNE9FucucBfkfpnFH0ey9Dw8mqKJjM/yDzx+vbwZ/X6xRVHJmGeNqrcGeNmFG`
      && `w758M+FEnlmgm1i3msAeuw7AtMuLVLppDCa2ATbeNY832L3NerNAz/SlTvpWJ32tk77XSV/sXJ7ioX4/7pqxV0FJkRWZsAQ+Yq50QK5A1laLs+x4NXMpVtnlJiJepkdmFDw7Bt8Nnzu8hJjaI/MT/LhkdVuK68nc`
      && `bmHS/ioen8cF6VXA65TcKnnh7wXskFdASVQiUZlEFRJVs2ienXYpdto0O/NixLzwHZ6zy80v4rtI8QVLfpeMmy/OH7/wnKzrMfjhH9P4CKS6uLQRewF2vD8vDmfvccwLUH4UfIciiWyW7OQFCyhpk5RQqESiMokq`
      && `JKpm0TwlpbI87JWLsCiwR4ESBcoUqFCgmgHzMyiVGmGv/AwIsEeBEgXKFKhQoJoB8zPolppBl5oBAfYoUKJAmQIVClQzYH4GpeJ07JWfARWnU6BEgTIFKhSoZsD8TwLqZWaAvXIzoMAeBUoUKFOgQoFqBkxmsHrl`
      && `9z4jwxsaPcPmPwWafwPPOMRUSVSTMa82NUX81QTZ1BLxgj/Z1BHxJjnV1FsT8dY02dQV8fYt2bQu4nVOskmoi+ymIN0oiOzGGd3YENkNJbqxKbJbNXRjS2R3MMjJCx2RnejTjWsiO42mG7siOx2lG9dFdkZHNjbq`
      && `IjtDohuR3yKCG02RVcjpxq7IknF6adRFluHRjYLIEhG6sSGy0JhuxCVX9ELNlsjCCbqxLTLHxvdBdskfa0NjW/OGljMG2zj0Nyr12loFPL6b2WffPWaf2hU4cH3fHSXfTEMbGB5+a1bg0HX9+Rf+pPlPRG/+H1BL`
      && `AwQUAAAAAABjU2ZdVZSWISgBAAAoAQAACwAAAF9yZWxzLy5yZWxz77u/PD94bWwgdmVyc2lvbj0iMS4wIiBlbmNvZGluZz0idXRmLTgiPz48UmVsYXRpb25zaGlwcyB4bWxucz0iaHR0cDovL3NjaGVtYXMub3Bl`
      && `bnhtbGZvcm1hdHMub3JnL3BhY2thZ2UvMjAwNi9yZWxhdGlvbnNoaXBzIj48UmVsYXRpb25zaGlwIFR5cGU9Imh0dHA6Ly9zY2hlbWFzLm9wZW54bWxmb3JtYXRzLm9yZy9vZmZpY2VEb2N1bWVudC8yMDA2L3Jl`
      && `bGF0aW9uc2hpcHMvb2ZmaWNlRG9jdW1lbnQiIFRhcmdldD0iL3hsL3dvcmtib29rLnhtbCIgSWQ9IlIxMjNlOTM4NjM5OWQ0ZTJhIiAvPjwvUmVsYXRpb25zaGlwcz5QSwMEFAAAAAgAY1NmXZsTPfkjAQAAkQMA`
      && `ABoAAAB4bC9fcmVscy93b3JrYm9vay54bWwucmVsc83TPW7DIBwF8Ksg9hrbgO1UcbJ06ZrmAhj+2Fb4sIC0ztk69Ei9QtUPVXbVoUukLgwP6enHk3h9ftnuZ2vQI4Q4etfiIssxAie9Gl3f4nPSNw3e77YHMCKN`
      && `3sVhnCKarXGxxUNK0y0hUQ5gRcz8BG62RvtgRYqZDz2ZhDyJHkiZ5xUJyw687kTHywR/afRajxLuvDxbcOmXYhLTxUDE6ChCD6nFZDZfWTZbg9G9avGhq7nilAuocmB5yTEiVwOlASysPR/R51ksVBUvaFfWG8kq`
      && `xvKmuKYqDiKAekhhdP3PtZZXCx7nkjayU7RjBWNVdU3ekw+nOACkNe07fn8AQFqu1+i6YYqyDeeaqU7/A165XE/UktagBdtQJkr6wSOrj7V7A1BLAwQUAAAACABjU2ZdoTvPThsBAADcAwAAEwAAAFtDb250ZW50`
      && `X1R5cGVzXS54bWy1k0FOwzAQRa8SeYtit10ghJJ2AWwBCS5gOZPEqj22PJOSno0FR+IKqC6qACFFVduNZzN+7//FfL5/VKvRu2IDiWzAWszlTBSAJjQWu1oM3JY3YrWsXrcRqBi9Q6pFzxxvlSLTg9ckQwQcvWtD`
      && `8ppJhtSpqM1ad6AWs9m1MgEZkEveMcSyuodWD46Lh5EB99rRO1Hc7fd2qlroGJ01mm1AtcHmj6QMbWsNNMEMHpAlxQS6oR6AvZN5Sq8tXmWw+teZwNFx0u9WMoHLO9TbSAfF0wZSsg0Uzzrxo/ZQCzU6Rbx1QPLM`
      && `DTN0Ss09eNi/85MDZMxk2V4naF44WezO3vkneyrIW0jr/JFUHqf3/x3mwD82yOLiQVS+1eUXUEsBAhQDFAAAAAgAYlNmXZ714cXeAAAAsgEAAA8AAAAAAAAAAAAAAKSBAAAAAHhsL3dvcmtib29rLnhtbFBLAQIU`
      && `AxQAAAAIAGJTZl1RGmgXhAIAAHMWAAANAAAAAAAAAAAAAACkgQsBAAB4bC9zdHlsZXMueG1sUEsBAhQDFAAAAAgAYlNmXfpcAVkDAwAA2g0AABMAAAAAAAAAAAAAAKSBugMAAHhsL3RoZW1lL3RoZW1lMS54bWxQ`
      && `SwECFAMUAAAACABiU2ZdDR656GUAAABzAAAAFAAAAAAAAAAAAAAApIHuBgAAeGwvc2hhcmVkU3RyaW5ncy54bWxQSwECFAMUAAAACABiU2ZdRM5sAhomAACRYQEAGAAAAAAAAAAAAAAApIGFBwAAeGwvd29ya3No`
      && `ZWV0cy9zaGVldDEueG1sUEsBAhQDFAAAAAgAY1NmXSB9gfvzDQAAVjoAABgAAAAAAAAAAAAAAKSB1S0AAHhsL3dvcmtzaGVldHMvc2hlZXQyLnhtbFBLAQIUAxQAAAAAAGNTZl1VlJYhKAEAACgBAAALAAAAAAAA`
      && `AAAAAACkgf47AABfcmVscy8ucmVsc1BLAQIUAxQAAAAIAGNTZl2bEz35IwEAAJEDAAAaAAAAAAAAAAAAAACkgU89AAB4bC9fcmVscy93b3JrYm9vay54bWwucmVsc1BLAQIUAxQAAAAIAGNTZl2hO89OGwEAANwD`
      && `AAATAAAAAAAAAAAAAACkgao+AABbQ29udGVudF9UeXBlc10ueG1sUEsFBgAAAAAJAAkASQIAAPY/AAAAAA==`.
    DATA lv_content TYPE xstring.
    CALL FUNCTION 'SCMS_BASE64_DECODE_STR'
      EXPORTING input = lv_base64
      IMPORTING output = lv_content
      EXCEPTIONS failed = 1 OTHERS = 2.
    IF sy-subrc <> 0 OR lv_content IS INITIAL.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Cannot build the APP1 Excel template'.
    ENDIF.
    save_binary( iv_content = lv_content
      iv_filename = 'App1_Sales_Order_Template.xlsx' iv_extension = 'xlsx' ).
  ENDMETHOD.

  METHOD close.
    CLEAR: mt_pending_create_ids, mv_pending_row, mv_pending_field,
           mv_pending_toolbar, mv_auto_save_requested, mv_in_save.
    IF mo_grid IS BOUND.
      mo_grid->free( EXCEPTIONS OTHERS = 1 ).
      FREE mo_grid.
    ENDIF.
    IF mo_container IS BOUND.
      mo_container->free( EXCEPTIONS OTHERS = 1 ).
      FREE mo_container.
    ENDIF.
  ENDMETHOD.
ENDCLASS.