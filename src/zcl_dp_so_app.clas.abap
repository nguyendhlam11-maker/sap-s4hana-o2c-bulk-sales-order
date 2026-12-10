"! APP1 backend - bulk Sales Order upload with ATP check (SAP S/4HANA, SD).
"! Single entry point EXECUTE( operation, JSON payload ) for UPLOAD, UPDATE, SIMULATE,
"! CREATE, REFRESH, REATP and DELETE. Same ExternalOrderId = one Sales Order, one item per row.
CLASS zcl_dp_so_app DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS execute
      IMPORTING iv_operation TYPE string iv_payload TYPE string
      RETURNING VALUE(rv_json) TYPE string
      RAISING zcx_dp_so_app.
private section.

  types:
    BEGIN OF ty_member_version,
           row_number TYPE string,
           data_version TYPE i,
         END OF ty_member_version .
  types:
    tt_member_versions TYPE STANDARD TABLE OF ty_member_version WITH EMPTY KEY .
  types:
    tt_rows TYPE STANDARD TABLE OF zdpso_row WITH EMPTY KEY .
  types:
    tt_returns TYPE STANDARD TABLE OF bapiret2 WITH EMPTY KEY .
  types:
    BEGIN OF ty_upload,
         file_name      TYPE string,
         content_base64 TYPE string,
         allow_partial  TYPE abap_bool,
       END OF ty_upload .
  types:
    BEGIN OF ty_selection,
             batch_id TYPE string,
             row_number TYPE string,
             data_version TYPE i,
             members TYPE tt_member_versions,
           END OF ty_selection .
  types:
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
    END OF ty_edit_row .
  types:
    tt_edit_rows TYPE STANDARD TABLE OF ty_edit_row WITH EMPTY KEY .
  types:
    BEGIN OF ty_update,
      batch_id TYPE string,
      rows     TYPE tt_edit_rows,
    END OF ty_update .
  types:
    BEGIN OF ty_ui_row,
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
             atp_date TYPE string,
             atp_status TYPE string,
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
            END OF ty_ui_row .
  types:
    tt_ui_rows TYPE STANDARD TABLE OF ty_ui_row WITH EMPTY KEY .
  types:
    BEGIN OF ty_response,
             batch_id TYPE string,
             rows TYPE tt_ui_rows,
           END OF ty_response .
  types:
    tt_sched TYPE STANDARD TABLE OF zdpso_sched
                    WITH EMPTY KEY .
  types:
    tt_draft TYPE STANDARD TABLE OF zdpso_draft
                 WITH EMPTY KEY .
  types:
    BEGIN OF ty_upload_data,
      rows      TYPE tt_rows,
      schedules TYPE tt_sched,
      drafts    TYPE tt_draft,
    END OF ty_upload_data .
  types:
    tt_atp_schedule TYPE STANDARD TABLE OF bapisdhedu WITH EMPTY KEY .

  constants C_VKORG type VKORG value 'DP01' ##NO_TEXT.
  constants C_VTWEG type VTWEG value 'DP' ##NO_TEXT.
  constants C_SPART type SPART value 'DP' ##NO_TEXT.
  constants C_AUART type AUART value 'ZDP1' ##NO_TEXT.
  constants C_WERKS type WERKS_D value 'DP01' ##NO_TEXT.

  class-methods RECONFIRM_ATP_BATCH
    importing
      !IV_BATCH type ZDPSO_BATCH-BATCH_ID
    raising
      ZCX_DP_SO_APP .
  "Delete non-SO APP1 rows incl. legacy errors; protect created/uncertain.
  class-methods DELETE_ROW
    importing
      !IV_BATCH type ZDPSO_BATCH-BATCH_ID
      !IV_ROW type ZDPSO_ROW-ROW_NUMBER
      !IV_EXPECTED_VERSION type I
    raising
      ZCX_DP_SO_APP .
  class-methods UPDATE_ROWS
    importing
      !IS_UPDATE type TY_UPDATE
    returning
      value(RV_BATCH) type ZDPSO_BATCH-BATCH_ID
    raising
      ZCX_DP_SO_APP .
  class-methods DRAFT_TO_ROW
    importing
      !IS_DRAFT type ZDPSO_DRAFT
    changing
      !CS_ROW type ZDPSO_ROW .
  class-methods CHECK_ATP_ROW
    importing
      !IV_BATCH type ZDPSO_BATCH-BATCH_ID
      !IV_ROW type ZDPSO_ROW-ROW_NUMBER
      !IV_EXPECTED_VERSION type I
      !IT_MEMBERS type TT_MEMBER_VERSIONS optional
    raising
      ZCX_DP_SO_APP .
  class-methods AUTHORIZE
    raising
      ZCX_DP_SO_APP .
  class-methods UPLOAD
    importing
      !IS_UPLOAD type TY_UPLOAD
    returning
      value(RV_BATCH) type ZDPSO_BATCH-BATCH_ID
    raising
      ZCX_DP_SO_APP .
  class-methods PARSE_XLSX
    importing
      !IV_XLSX type XSTRING
      !IV_NAME type STRING
    returning
      value(RS_DATA) type TY_UPLOAD_DATA
    raising
      ZCX_DP_SO_APP .
  class-methods PARSE_DATE
    importing
      !IV_TEXT type STRING
    returning
      value(RV_DATE) type DATS
    raising
      ZCX_DP_SO_APP .
  class-methods VALIDATE_ROW
    changing
      !CS_ROW type ZDPSO_ROW .
  "Unit input uses English external codes; comparisons use internal SAP keys.
  class-methods NORMALIZE_UNIT
    importing
      !IV_TEXT type STRING
    returning
      value(RV_UNIT) type MEINS
    raising
      ZCX_DP_SO_APP .
  class-methods VALIDATE_MATERIAL_UNIT
    importing
      !IV_MATERIAL type MATNR
      !IV_BASE_UNIT type MEINS
    changing
      !CV_UNIT type MEINS
    raising
      ZCX_DP_SO_APP .
  class-methods CHECK_REFERENCE
    changing
      !CS_ROW type ZDPSO_ROW .
  class-methods CREATE_ROW
    importing
      !IV_BATCH type ZDPSO_BATCH-BATCH_ID
      !IV_ROW type ZDPSO_ROW-ROW_NUMBER
      !IV_EXPECTED_VERSION type I optional
      !IT_MEMBERS type TT_MEMBER_VERSIONS optional
    raising
      ZCX_DP_SO_APP .
  class-methods READ_RESPONSE
    importing
      !IV_BATCH type ZDPSO_BATCH-BATCH_ID
    returning
      value(RV_JSON) type STRING
    raising
      ZCX_DP_SO_APP .
  class-methods ORDER_FINGERPRINT
    importing
      !IT_ROWS type TT_ROWS
      !IT_SCHEDULES type TT_SCHED
    returning
      value(RV_FINGERPRINT) type STRING .
  class-methods VALIDATE_GROUPS
    importing
      !IT_SCHEDULES type TT_SCHED optional
    changing
      !CT_ROWS type TT_ROWS .
  class-methods VERIFY_MEMBERS
    importing
      !IT_ROWS type TT_ROWS
      !IT_MEMBERS type TT_MEMBER_VERSIONS
      !IV_EXPECTED_VERSION type I
    raising
      ZCX_DP_SO_APP .
  class-methods SIMULATE_GROUP
    importing
      !IT_ROWS type TT_ROWS
      !IT_SCHEDULES type TT_SCHED
    returning
      value(RT_SCHEDULE) type TT_ATP_SCHEDULE
    raising
      ZCX_DP_SO_APP .
  class-methods SAVE_GROUP_ATP
    importing
      !IT_ROWS type TT_ROWS
      !IT_SCHEDULE type TT_ATP_SCHEDULE
      !IV_ERROR type STRING optional
    raising
      ZCX_DP_SO_APP .
  class-methods PROCESS_GROUP
    importing
      !IV_BATCH type ZDPSO_BATCH-BATCH_ID
      !IV_ROW type ZDPSO_ROW-ROW_NUMBER
      !IV_EXPECTED_VERSION type I
      !IT_MEMBERS type TT_MEMBER_VERSIONS
      !IV_SIMULATE type ABAP_BOOL
    raising
      ZCX_DP_SO_APP .
ENDCLASS.



CLASS ZCL_DP_SO_APP IMPLEMENTATION.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>AUTHORIZE
* +-------------------------------------------------------------------------------------------------+
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD authorize.
    AUTHORITY-CHECK OBJECT 'V_VBAK_VKO'
      ID 'ACTVT' FIELD '01' ID 'VKORG' FIELD c_vkorg
      ID 'VTWEG' FIELD c_vtweg ID 'SPART' FIELD c_spart.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Missing Sales Order create authorization for DP01/DP/DP'.
    ENDIF.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Public Method ZCL_DP_SO_APP=>EXECUTE
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_OPERATION                   TYPE        STRING
* | [--->] IV_PAYLOAD                     TYPE        STRING
* | [<-()] RV_JSON                        TYPE        STRING
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD execute.
  authorize( ).
  IF strlen( iv_payload ) > 7200000.
    RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Request too large'.
  ENDIF.
  DATA ls_update TYPE ty_update.
  DATA ls_upload TYPE ty_upload.
  DATA ls_selection TYPE ty_selection.
  DATA lv_batch TYPE zdpso_batch-batch_id.
  DATA lv_row TYPE zdpso_row-row_number.
  CASE iv_operation.
    WHEN 'UPLOAD'.
      /ui2/cl_json=>deserialize( EXPORTING json = iv_payload
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case CHANGING data = ls_upload ).
      lv_batch = upload( ls_upload ).
    WHEN 'UPDATE'.
      /ui2/cl_json=>deserialize( EXPORTING json = iv_payload
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case
        CHANGING data = ls_update ).
      lv_batch = update_rows( ls_update ).
    WHEN 'CREATE' OR 'REFRESH' OR 'SIMULATE' OR 'DELETE' OR 'REATP'.
      /ui2/cl_json=>deserialize( EXPORTING json = iv_payload
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case CHANGING data = ls_selection ).
      FIND REGEX '^[A-Fa-f0-9]{32}$' IN ls_selection-batch_id.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid BatchId'.
      ENDIF.
      lv_batch = to_upper( ls_selection-batch_id ).
      SELECT SINGLE created_by FROM zdpso_batch INTO @DATA(lv_owner)
        WHERE batch_id = @lv_batch.
      IF sy-subrc <> 0 OR lv_owner <> sy-uname.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Batch not found for this user'.
      ENDIF.
      IF iv_operation = 'CREATE' OR iv_operation = 'SIMULATE' OR iv_operation = 'DELETE'.
        FIND REGEX '^[0-9]{1,6}$' IN ls_selection-row_number.
        IF sy-subrc <> 0 OR ls_selection-row_number = '0'.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid RowNumber'.
        ENDIF.
        lv_row = ls_selection-row_number.
        CASE iv_operation.
          WHEN 'SIMULATE'.
            check_atp_row( iv_batch = lv_batch iv_row = lv_row
              iv_expected_version = ls_selection-data_version it_members = ls_selection-members ).
          WHEN 'DELETE'.
            delete_row( iv_batch = lv_batch iv_row = lv_row
              iv_expected_version = ls_selection-data_version ).
          WHEN 'CREATE'.
            create_row( iv_batch = lv_batch iv_row = lv_row
              iv_expected_version = ls_selection-data_version it_members = ls_selection-members ).
        ENDCASE.
      ENDIF.
    WHEN OTHERS.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Unsupported operation'.
  ENDCASE.
  IF iv_operation = 'DELETE'.
    SELECT SINGLE batch_id FROM zdpso_batch INTO @DATA(lv_still_exists)
      WHERE batch_id = @lv_batch.
    IF sy-subrc <> 0.
      DATA(ls_empty) = VALUE ty_response( batch_id = lv_batch ).
      rv_json = /ui2/cl_json=>serialize( data = ls_empty
        pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
      RETURN.
    ENDIF.
  ENDIF.
  "REFRESH is read-only. Only the explicit REATP operation may change a Sales Order.
  IF iv_operation = 'REATP'.
    reconfirm_atp_batch( iv_batch = lv_batch ).
  ENDIF.
  rv_json = read_response( lv_batch ).
ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>UPLOAD
* +-------------------------------------------------------------------------------------------------+
* | [--->] IS_UPLOAD                      TYPE        TY_UPLOAD
* | [<-()] RV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD upload.

  "1. Check file name and decode XLSX
  FIND REGEX '\.xlsx$' IN is_upload-file_name IGNORING CASE.
  IF sy-subrc <> 0 OR strlen( is_upload-file_name ) > 128
     OR is_upload-content_base64 IS INITIAL.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = 'Select an .xlsx file, name up to 128 characters'.
  ENDIF.

  DATA lv_xlsx TYPE xstring.
  CALL FUNCTION 'SCMS_BASE64_DECODE_STR'
    EXPORTING input = is_upload-content_base64
    IMPORTING output = lv_xlsx
    EXCEPTIONS failed = 1 OTHERS = 2.
  IF sy-subrc <> 0 OR xstrlen( lv_xlsx ) > 5242880.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = 'Invalid Base64 or file exceeds 5 MiB'.
  ENDIF.

  "2. Parse order rows and optional Schedules worksheet
  DATA(ls_data) = parse_xlsx(
    iv_xlsx = lv_xlsx
    iv_name = is_upload-file_name ).
  DATA(lt_rows)   = ls_data-rows.
  DATA(lt_sched)  = ls_data-schedules.
  DATA(lt_drafts) = ls_data-drafts.

  IF lines( lt_drafts ) <> lines( lt_rows ).
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = 'Internal error: draft and order row counts differ'.
  ENDIF.

  "3. Create batch identifier
  TRY.
      rv_batch = cl_system_uuid=>create_uuid_c32_static( ).
    CATCH cx_uuid_error.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Could not generate BatchId'.
  ENDTRY.

  DATA ls_batch TYPE zdpso_batch.
  ls_batch = VALUE #(
    mandt         = sy-mandt
    batch_id      = rv_batch
    created_by    = sy-uname
    file_name     = is_upload-file_name
    sales_org     = c_vkorg
    distr_channel = c_vtweg
    division      = c_spart
    order_type    = c_auart ).
  GET TIME STAMP FIELD ls_batch-created_at.

  "Initialize each draft before any database write.
  LOOP AT lt_drafts ASSIGNING FIELD-SYMBOL(<draft>).
    <draft>-mandt        = sy-mandt.
    <draft>-batch_id     = rv_batch.
    <draft>-data_version = 1.
    <draft>-changed_by   = sy-uname.
    GET TIME STAMP FIELD <draft>-changed_at.
  ENDLOOP.

  "4. Validate and normalize order rows
  LOOP AT lt_rows ASSIGNING FIELD-SYMBOL(<row>).
    <row>-mandt    = sy-mandt.
    <row>-batch_id = rv_batch.

    IF is_upload-allow_partial = abap_true.
      <row>-part_dlv = 'D'.
    ELSE.
      CLEAR <row>-part_dlv.
    ENDIF.

    GET TIME STAMP FIELD <row>-updated_at.
    IF <row>-status <> 'V'.
      validate_row( CHANGING cs_row = <row> ).
    ENDIF.
  ENDLOOP.

  "5. Synchronize schedules with validated order units BEFORE checks
  LOOP AT lt_sched ASSIGNING FIELD-SYMBOL(<sched>).
    <sched>-mandt    = sy-mandt.
    <sched>-batch_id = rv_batch.

    READ TABLE lt_rows INTO DATA(ls_unit_row)
      WITH KEY row_number = <sched>-row_number.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Schedule does not match an Upload row'.
    ENDIF.

    "Schedule quantities are entered in the same sales unit as the order.
    <sched>-unit = ls_unit_row-unit.
  ENDLOOP.

  "6. Validate schedule totals for rows not already invalid
  "The parser rejects incomplete Schedules sheets; an empty lt_sched
  "therefore represents an old Upload-only workbook.
  IF lt_sched IS NOT INITIAL.
    LOOP AT lt_rows ASSIGNING FIELD-SYMBOL(<check_row>).
      IF <check_row>-status = 'V'.
        CONTINUE.
      ENDIF.

      DATA(lv_total_qty) = CONV zdpso_row-quantity( 0 ).
      DATA(lv_sched_count) = 0.
      DATA(lv_sched_invalid) = abap_false.

      LOOP AT lt_sched INTO DATA(ls_check_sched)
        WHERE row_number = <check_row>-row_number.
        lv_sched_count = lv_sched_count + 1.

        IF ls_check_sched-req_qty <= 0.
          <check_row>-status = 'V'.
          <check_row>-message = 'Schedule quantity must be positive'.
          lv_sched_invalid = abap_true.
          EXIT.
        ENDIF.
        IF ls_check_sched-req_date IS INITIAL.
          <check_row>-status = 'V'.
          <check_row>-message = 'Schedule delivery date is missing'.
          lv_sched_invalid = abap_true.
          EXIT.
        ENDIF.
        IF ls_check_sched-unit <> <check_row>-unit.
          <check_row>-status = 'V'.
          <check_row>-message = 'Schedule unit differs from order unit'.
          lv_sched_invalid = abap_true.
          EXIT.
        ENDIF.

        lv_total_qty = lv_total_qty + ls_check_sched-req_qty.
      ENDLOOP.

      IF lv_sched_invalid = abap_true.
        CONTINUE.
      ENDIF.
      IF lv_sched_count = 0.
        <check_row>-status = 'V'.
        <check_row>-message = 'Missing delivery schedules for this order'.
      ELSEIF lv_total_qty <> <check_row>-quantity.
        <check_row>-status = 'V'.
        <check_row>-message = 'Total schedule quantity must equal order quantity'.
      ENDIF.
    ENDLOOP.
  ENDIF.

  "7. Group same source IDs and compare complete replayed orders.
  validate_groups( EXPORTING it_schedules = lt_sched CHANGING ct_rows = lt_rows ).

  "8. Persist batch, order rows, raw drafts and schedules atomically.
  "Catch SQL exceptions as well as nonzero return codes.
  TRY.
      INSERT zdpso_batch FROM @ls_batch.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = 'Could not save batch'.
      ENDIF.

      INSERT zdpso_row FROM TABLE @lt_rows.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = 'Could not save upload rows'.
      ENDIF.

      INSERT zdpso_draft FROM TABLE @lt_drafts.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = 'Could not save editable input drafts'.
      ENDIF.

      IF lt_sched IS NOT INITIAL.
        INSERT zdpso_sched FROM TABLE @lt_sched.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Could not save delivery schedules'.
        ENDIF.
      ENDIF.

    CATCH cx_sy_open_sql_db INTO DATA(lx_draft_sql).
      ROLLBACK WORK.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          |Upload was not saved: { lx_draft_sql->get_text( ) }|.

    CATCH zcx_dp_so_app INTO DATA(lx_draft_save).
      ROLLBACK WORK.
      RAISE EXCEPTION lx_draft_save.
  ENDTRY.

  COMMIT WORK AND WAIT.

ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>PARSE_XLSX
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_XLSX                        TYPE        XSTRING
* | [--->] IV_NAME                        TYPE        STRING
* | [<-()] RS_DATA                        TYPE        TY_UPLOAD_DATA
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD parse_xlsx.
    FIELD-SYMBOLS: <sheet> TYPE STANDARD TABLE, <excel_row> TYPE any, <cell> TYPE any.
    DATA lt_headers TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    lt_headers = VALUE #( ( `ExternalOrderId` ) ( `Customer` ) ( `Material` )
      ( `Quantity` ) ( `RequestedDate` ) ( `Plant` ) ( `Unit` ) ).
    TRY.
        "Reject 1904 date system to avoid silently shifting dates by 1462 days.
        DATA(lo_zip) = NEW cl_abap_zip( ).
        lo_zip->load( EXPORTING zip = iv_xlsx EXCEPTIONS zip_parse_error = 1 OTHERS = 2 ).
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'File is not a valid XLSX archive'.
        ENDIF.
        lo_zip->get( EXPORTING name = 'xl/workbook.xml' IMPORTING content = DATA(lv_wb)
          EXCEPTIONS zip_index_error = 1 zip_decompression_error = 2 OTHERS = 3 ).
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'XLSX workbook.xml is missing'.
        ENDIF.
        DATA(lv_xml) = cl_abap_codepage=>convert_from( lv_wb ).
        FIND REGEX 'date1904\s*=\s*"(1|true)"' IN lv_xml.
        IF sy-subrc = 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Use Excel 1900 date system or ISO text dates in a 1900 workbook'.
        ENDIF.
        "Reject unrelated XLSX workbooks before the BRFplus-based Excel reader.
        FIND REGEX 'name="Upload"' IN lv_xml.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
            'Invalid Excel file: missing Upload worksheet. Use APP1 template.'.
        ENDIF.
        LOOP AT lo_zip->files INTO DATA(ls_zip_file).
          IF ls_zip_file-name CP 'xl/worksheets/*.xml'.
            DATA lv_sheet_xml TYPE xstring.
            lo_zip->get( EXPORTING name = ls_zip_file-name IMPORTING content = lv_sheet_xml
              EXCEPTIONS zip_index_error = 1 zip_decompression_error = 2 OTHERS = 3 ).
            IF sy-subrc <> 0 OR xstrlen( lv_sheet_xml ) > 10000000.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid or oversized worksheet XML'.
            ENDIF.
            DATA(lv_sheet_text) = cl_abap_codepage=>convert_from( lv_sheet_xml ).
            FIND REGEX '<([A-Za-z0-9_]+:)?f([[:space:]>])' IN lv_sheet_text.
            IF sy-subrc = 0.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Replace Excel formulas with values before uploading'.
            ENDIF.
          ENDIF.
        ENDLOOP.
        DATA(lo_excel) = NEW cl_fdt_xl_spreadsheet( document_name = iv_name xdocument = iv_xlsx ).
        DATA lt_names TYPE STANDARD TABLE OF string WITH EMPTY KEY.
        lo_excel->if_fdt_doc_spreadsheet~get_worksheet_names( IMPORTING worksheet_names = lt_names ).
        READ TABLE lt_names WITH KEY table_line = 'Upload' TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Worksheet must be named Upload'.
        ENDIF.
        DATA(lr_sheet) = lo_excel->if_fdt_doc_spreadsheet~get_itab_from_worksheet( 'Upload' ).
        ASSIGN lr_sheet->* TO <sheet>.
        IF <sheet> IS NOT ASSIGNED OR lines( <sheet> ) < 2 OR lines( <sheet> ) > 501.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Upload requires 1 to 500 data rows and one header row'.
        ENDIF.
        READ TABLE <sheet> INDEX 1 ASSIGNING <excel_row>.
        DO 7 TIMES.
          DATA(lv_col) = sy-index.
          ASSIGN COMPONENT lv_col OF STRUCTURE <excel_row> TO <cell>.
          IF sy-subrc <> 0 OR <cell> <> lt_headers[ lv_col ].
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
              'Header must be ExternalOrderId,Customer,Material,Quantity,RequestedDate,Plant,Unit in that order'.
          ENDIF.
        ENDDO.
        ASSIGN COMPONENT 8 OF STRUCTURE <excel_row> TO <cell>.
        IF sy-subrc = 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Remove extra columns from Upload worksheet'.
        ENDIF.
        LOOP AT <sheet> ASSIGNING <excel_row> FROM 2.
          DATA(lv_excel_line) = sy-tabix.
          DATA lt_cells TYPE STANDARD TABLE OF string WITH EMPTY KEY.
          CLEAR lt_cells.
          DO 7 TIMES.
            ASSIGN COMPONENT sy-index OF STRUCTURE <excel_row> TO <cell>.
            IF sy-subrc = 0.
              DATA(lv_cell) = CONV string( <cell> ).
              SHIFT lv_cell LEFT DELETING LEADING space.
              SHIFT lv_cell RIGHT DELETING TRAILING space.
              APPEND lv_cell TO lt_cells.
            ELSE.
              APPEND `` TO lt_cells.
            ENDIF.
          ENDDO.
          IF lt_cells[ 1 ] IS INITIAL AND lt_cells[ 2 ] IS INITIAL
            AND lt_cells[ 3 ] IS INITIAL AND lt_cells[ 4 ] IS INITIAL
            AND lt_cells[ 5 ] IS INITIAL AND lt_cells[ 6 ] IS INITIAL
            AND lt_cells[ 7 ] IS INITIAL.
            CONTINUE.
          ENDIF.
          "Keep all seven parsed strings before numeric/date conversion.
          "Do not silently truncate values that exceed the draft field size.
          LOOP AT lt_cells INTO DATA(lv_draft_cell).
            DATA(lv_draft_column) = sy-tabix.
            IF strlen( lv_draft_cell ) > 255.
              RAISE EXCEPTION TYPE zcx_dp_so_app
                EXPORTING iv_detail =
                  |Excel row { lv_excel_line }, column { lv_draft_column }: maximum 255 characters; correct the file|.
            ENDIF.
          ENDLOOP.

          DATA ls_draft TYPE zdpso_draft.
          CLEAR ls_draft.
          ls_draft-row_number   = lv_excel_line.
          ls_draft-raw_ext_id   = lt_cells[ 1 ].
          ls_draft-raw_customer = lt_cells[ 2 ].
          ls_draft-raw_material = lt_cells[ 3 ].
          ls_draft-raw_qty      = lt_cells[ 4 ].
          ls_draft-raw_req_date = lt_cells[ 5 ].
          ls_draft-raw_plant    = lt_cells[ 6 ].
          ls_draft-raw_unit     = lt_cells[ 7 ].
          APPEND ls_draft TO rs_data-drafts.

          DATA ls_row TYPE zdpso_row.
          CLEAR ls_row.
          ls_row-row_number = lv_excel_line.
          IF strlen( lt_cells[ 1 ] ) <= 35.
            ls_row-external_order_id = to_upper( lt_cells[ 1 ] ).
          ENDIF.
          TRY.
              IF strlen( lt_cells[ 1 ] ) > 35 OR strlen( lt_cells[ 2 ] ) > 10
                OR strlen( lt_cells[ 3 ] ) > 18 OR strlen( lt_cells[ 6 ] ) > 4
                OR strlen( lt_cells[ 7 ] ) > 3.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
                  'Field too long: source id 35, customer 10, material 18, plant 4, unit 3'.
              ENDIF.
              ls_row-external_order_id = to_upper( lt_cells[ 1 ] ).
              ls_row-plant = to_upper( lt_cells[ 6 ] ).
              CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
                EXPORTING input = lt_cells[ 2 ] IMPORTING output = ls_row-customer.
              CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
                EXPORTING input = lt_cells[ 3 ] IMPORTING output = ls_row-material
                EXCEPTIONS length_error = 1 OTHERS = 2.
              IF sy-subrc <> 0.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid material number'.
              ENDIF.
              FIND REGEX '^[0-9]{1,10}(\.[0-9]{1,3})?$' IN lt_cells[ 4 ].
              IF sy-subrc <> 0.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
                  'Quantity must be a positive number, decimal dot, up to 3 decimal places'.
              ENDIF.
              ls_row-quantity = lt_cells[ 4 ].
              ls_row-requested_date = parse_date( lt_cells[ 5 ] ).
              ls_row-unit = normalize_unit( lt_cells[ 7 ] ).
            CATCH zcx_dp_so_app INTO DATA(lx_row).
              ls_row-status = 'V'.
              ls_row-message = lx_row->detail.
          ENDTRY.
         APPEND ls_row TO rs_data-rows.
        ENDLOOP.
       IF rs_data-rows IS INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'No nonempty data rows'.
        ENDIF.

"Assign item 10/20/... within each source order in original Excel row order.
DATA lt_item_ids TYPE SORTED TABLE OF zdpso_row-external_order_id WITH UNIQUE KEY table_line.
LOOP AT rs_data-rows INTO DATA(ls_number_source).
  IF ls_number_source-external_order_id IS NOT INITIAL.
    INSERT ls_number_source-external_order_id INTO TABLE lt_item_ids.
  ENDIF.
ENDLOOP.
LOOP AT lt_item_ids INTO DATA(lv_number_id).
  DATA lv_item_index TYPE i.
  CLEAR lv_item_index.
  LOOP AT rs_data-rows ASSIGNING FIELD-SYMBOL(<number_row>) WHERE external_order_id = lv_number_id.
    lv_item_index = lv_item_index + 10.
    <number_row>-item_number = lv_item_index.
  ENDLOOP.
ENDLOOP.

" Read optional Schedules worksheet
READ TABLE lt_names
  WITH KEY table_line = 'Schedules'
  TRANSPORTING NO FIELDS.

IF sy-subrc = 0.

  DATA(lr_sched_sheet) =
    lo_excel->if_fdt_doc_spreadsheet~get_itab_from_worksheet(
      'Schedules'
    ).

  FIELD-SYMBOLS <sched_sheet> TYPE STANDARD TABLE.
  ASSIGN lr_sched_sheet->* TO <sched_sheet>.

  IF <sched_sheet> IS NOT ASSIGNED.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = 'Invalid Schedules worksheet'.
  ENDIF.

  IF lines( <sched_sheet> ) < 2 OR
     lines( <sched_sheet> ) > 2001.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail =
        'Schedules requires 1 to 2000 data rows'.
  ENDIF.

  READ TABLE <sched_sheet> INDEX 1 ASSIGNING <excel_row>.

  DATA lt_sched_headers TYPE STANDARD TABLE OF string
    WITH EMPTY KEY.

  lt_sched_headers = VALUE #(
    ( `ExternalOrderId` )
    ( `ScheduleLine` )
    ( `DeliveryDate` )
    ( `Quantity` )
  ).

  DO 4 TIMES.
    ASSIGN COMPONENT sy-index
      OF STRUCTURE <excel_row> TO <cell>.

    IF sy-subrc <> 0 OR
       <cell> <> lt_sched_headers[ sy-index ].
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          'Invalid Schedules headers'.
    ENDIF.
  ENDDO.

  DATA lv_has_item_column TYPE abap_bool.
  ASSIGN COMPONENT 5 OF STRUCTURE <excel_row> TO <cell>.
  IF sy-subrc = 0.
    IF <cell> <> 'ItemNumber'.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Optional fifth Schedules header must be ItemNumber'.
    ENDIF.
    lv_has_item_column = abap_true.
  ENDIF.
  ASSIGN COMPONENT 6 OF STRUCTURE <excel_row> TO <cell>.
  IF sy-subrc = 0.
    RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Schedules allows 4 columns or 5 with ItemNumber'.
  ENDIF.

  LOOP AT <sched_sheet> ASSIGNING <excel_row> FROM 2.

    DATA lv_sched_id TYPE string.
    DATA lv_sched_no TYPE string.
    DATA lv_sched_date TYPE string.
    DATA lv_sched_qty TYPE string.

    CLEAR:
      lv_sched_id,
      lv_sched_no,
      lv_sched_date,
      lv_sched_qty.

    ASSIGN COMPONENT 1 OF STRUCTURE <excel_row> TO <cell>.
    IF sy-subrc = 0.
      lv_sched_id = <cell>.
    ENDIF.

    ASSIGN COMPONENT 2 OF STRUCTURE <excel_row> TO <cell>.
    IF sy-subrc = 0.
      lv_sched_no = <cell>.
    ENDIF.

    ASSIGN COMPONENT 3 OF STRUCTURE <excel_row> TO <cell>.
    IF sy-subrc = 0.
      lv_sched_date = <cell>.
    ENDIF.

    ASSIGN COMPONENT 4 OF STRUCTURE <excel_row> TO <cell>.
    IF sy-subrc = 0.
      lv_sched_qty = <cell>.
    ENDIF.

    CONDENSE lv_sched_id.
    CONDENSE lv_sched_no.
    CONDENSE lv_sched_date.
    CONDENSE lv_sched_qty.

    IF lv_sched_id IS INITIAL AND
       lv_sched_no IS INITIAL AND
       lv_sched_date IS INITIAL AND
       lv_sched_qty IS INITIAL.
      CONTINUE.
    ENDIF.

    TRANSLATE lv_sched_id TO UPPER CASE.

"Multi-item schedules require an explicit item discriminator in column 5.
DATA lv_schedule_item TYPE zdpso_row-item_number.
CLEAR lv_schedule_item.
IF lv_has_item_column = abap_true.
  ASSIGN COMPONENT 5 OF STRUCTURE <excel_row> TO <cell>.
  IF sy-subrc <> 0.
    RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Missing Schedules ItemNumber'.
  ENDIF.
  DATA(lv_schedule_item_text) = CONV string( <cell> ).
  CONDENSE lv_schedule_item_text.
  FIND REGEX '^[0-9]{1,6}$' IN lv_schedule_item_text.
  IF sy-subrc <> 0 OR lv_schedule_item_text = '0'.
    RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Schedules ItemNumber must be a positive item number'.
  ENDIF.
  lv_schedule_item = lv_schedule_item_text.
ENDIF.
DATA(lv_parent_count) = 0.
DATA ls_parent TYPE zdpso_row.
CLEAR ls_parent.
LOOP AT rs_data-rows INTO DATA(ls_parent_candidate) WHERE external_order_id = lv_sched_id.
  IF lv_has_item_column = abap_true AND ls_parent_candidate-item_number <> lv_schedule_item.
    CONTINUE.
  ENDIF.
  lv_parent_count = lv_parent_count + 1.
  ls_parent = ls_parent_candidate.
ENDLOOP.
IF lv_parent_count <> 1.
  RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
    'Schedule must match one Upload item; use fifth column ItemNumber for a multi-item order'.
ENDIF.

    FIND REGEX '^[0-9]{1,4}$'
      IN lv_sched_no.

    IF sy-subrc <> 0 OR lv_sched_no = '0'.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          'ScheduleLine must be a positive integer'.
    ENDIF.

    FIND REGEX '^[0-9]{1,10}(\.[0-9]{1,3})?$'
      IN lv_sched_qty.

    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          'Invalid Schedules quantity'.
    ENDIF.

    DATA ls_sched TYPE zdpso_sched.
    CLEAR ls_sched.

    ls_sched-row_number = ls_parent-row_number.
    ls_sched-sched_line = lv_sched_no.
    ls_sched-req_date = parse_date( lv_sched_date ).
    ls_sched-req_qty = lv_sched_qty.
    ls_sched-unit = ls_parent-unit.

    IF ls_sched-req_qty <= 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          'Schedule quantity must be greater than zero'.
    ENDIF.

    READ TABLE rs_data-schedules
      WITH KEY row_number = ls_sched-row_number
               sched_line = ls_sched-sched_line
      TRANSPORTING NO FIELDS.

    IF sy-subrc = 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          'Duplicate ScheduleLine for the same order'.
    ENDIF.

    APPEND ls_sched TO rs_data-schedules.

  ENDLOOP.

"Ensure every Upload row has delivery schedules
LOOP AT rs_data-rows INTO DATA(ls_upload_check).

  READ TABLE rs_data-schedules
    WITH KEY row_number = ls_upload_check-row_number
    TRANSPORTING NO FIELDS.

  IF sy-subrc <> 0.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail =
        'Schedules sheet is missing delivery schedules for an Upload row'.
  ENDIF.

ENDLOOP.


ENDIF.

      CATCH zcx_dp_so_app INTO DATA(lx_app).
        RAISE EXCEPTION lx_app.
      CATCH cx_root INTO DATA(lx_excel).
        DATA(lv_excel_reader_error) = lx_excel->get_text( ).
        IF lv_excel_reader_error CS 'BRFplus' OR
           lv_excel_reader_error CS 'FDT'.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
            'Excel upload failed (BRFplus reader error). Try the APP1 template.'.
        ENDIF.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
          |Cannot read Excel workbook: { lv_excel_reader_error }|.
    ENDTRY.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>PARSE_DATE
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_TEXT                        TYPE        STRING
* | [<-()] RV_DATE                        TYPE        DATS
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD parse_date.
    FIND REGEX '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' IN iv_text.
    IF sy-subrc = 0.
      rv_date = iv_text(4) && iv_text+5(2) && iv_text+8(2).
    ELSE.
      FIND REGEX '^[0-9]{2}/[0-9]{2}/[0-9]{4}$' IN iv_text.
      IF sy-subrc = 0.
        rv_date = iv_text+6(4) && iv_text+3(2) && iv_text(2).
      ELSE.
        FIND REGEX '^[0-9]{2,7}(\.0+)?$' IN iv_text.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Date must be YYYY-MM-DD, DD/MM/YYYY, or an Excel date'.
        ENDIF.
        DATA(lv_serial) = CONV i( CONV decfloat34( iv_text ) ).
        IF lv_serial < 61 OR lv_serial > 2958465.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Excel date is outside the supported range'.
        ENDIF.
        rv_date = '18991230'.
        rv_date = rv_date + lv_serial.
      ENDIF.
    ENDIF.
    CALL FUNCTION 'DATE_CHECK_PLAUSIBILITY'
      EXPORTING date = rv_date EXCEPTIONS plausibility_check_failed = 1 OTHERS = 2.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'RequestedDate is invalid'.
    ENDIF.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>VALIDATE_ROW
* +-------------------------------------------------------------------------------------------------+
* | [<-->] CS_ROW                         TYPE        ZDPSO_ROW
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD validate_row.
    cs_row-status = 'R'.
    CLEAR cs_row-message.
    TRY.
        "Convert CHAR(35) to STRING so right-padding blanks do not break the end anchor.
        DATA(lv_external_id) = CONV string( cs_row-external_order_id ).
        FIND REGEX '^[A-Z0-9][A-Z0-9_./-]{0,34}$' IN lv_external_id.
        IF sy-subrc <> 0 OR cs_row-customer IS INITIAL OR cs_row-material IS INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Required source id, Customer or Material missing/invalid'.
        ENDIF.
        IF cs_row-quantity <= 0 OR cs_row-plant <> c_werks.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Quantity must exceed zero and Plant must be DP01'.
        ENDIF.
        "Resolve omitted Unit before comparing a replay to its persisted source data.
        IF cs_row-unit IS INITIAL.
          SELECT SINGLE meins FROM mara INTO @cs_row-unit WHERE matnr = @cs_row-material.
        ENDIF.
        check_reference( CHANGING cs_row = cs_row ).
        IF cs_row-status <> 'R'.
          RETURN. "Return existing/uncertain outcomes even when a former delivery date is now in the past.
        ENDIF.
        IF cs_row-requested_date < sy-datum OR cs_row-requested_date IS INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Requested date is missing or in the past'.
        ENDIF.
        SELECT SINGLE * FROM zi_dp_so_customer INTO @DATA(ls_cust)
          WHERE Customer = @cs_row-customer AND SalesOrganization = @c_vkorg
          AND DistributionChannel = @c_vtweg AND Division = @c_spart.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Customer is not extended to DP01/DP/DP; use the actual KUNNR, not a display alias'.
        ENDIF.
        IF ls_cust-GeneralDeletionFlag IS NOT INITIAL OR ls_cust-SalesDeletionFlag IS NOT INITIAL
          OR ls_cust-GeneralOrderBlock IS NOT INITIAL OR ls_cust-SalesOrderBlock IS NOT INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Customer is deleted or blocked for orders'.
        ENDIF.
        SELECT SINGLE * FROM zi_dp_so_material INTO @DATA(ls_mat)
          WHERE Material = @cs_row-material AND Plant = @cs_row-plant
          AND SalesOrganization = @c_vkorg AND DistributionChannel = @c_vtweg.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Material is not extended to Plant DP01 and Sales Org DP01/channel DP'.
        ENDIF.
        IF ls_mat-GeneralDeletionFlag IS NOT INITIAL OR ls_mat-PlantDeletionFlag IS NOT INITIAL
          OR ls_mat-SalesDeletionFlag IS NOT INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Material is flagged for deletion'.
        ENDIF.
        validate_material_unit(
          EXPORTING iv_material = cs_row-material iv_base_unit = ls_mat-BaseUnit
          CHANGING cv_unit = cs_row-unit ).
        SELECT SINGLE werks FROM tvkwz INTO @DATA(lv_plant)
          WHERE vkorg = @c_vkorg AND vtweg = @c_vtweg AND werks = @cs_row-plant.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Plant is not assigned to the sales organization/channel'.
        ENDIF.
        cs_row-message = 'Master data valid; standard pricing, partner, scheduling and ATP run when creating the order'.
        check_reference( CHANGING cs_row = cs_row ).
      CATCH zcx_dp_so_app INTO DATA(lx).
        cs_row-status = 'V'.
        cs_row-message = lx->detail.
    ENDTRY.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>CHECK_REFERENCE
* +-------------------------------------------------------------------------------------------------+
* | [<-->] CS_ROW                         TYPE        ZDPSO_ROW
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD check_reference.
    SELECT SINGLE * FROM zdpso_ref INTO @DATA(ls_ref)
      WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
        AND division = @c_spart AND external_id = @cs_row-external_order_id.
    IF sy-subrc <> 0. RETURN. ENDIF.
    IF ls_ref-sales_order IS INITIAL.
      cs_row-status = 'P'.
      cs_row-message = 'Source order is reserved or uncertain; inspect the original batch and SM13'.
    ELSE.
      "Provisional only: VALIDATE_GROUPS must compare ALL items before persistence.
      cs_row-status = 'S'.
      cs_row-sales_order = ls_ref-sales_order.
      cs_row-message = 'Existing reference; complete order comparison required'.
    ENDIF.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>CREATE_ROW
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [--->] IV_ROW                         TYPE        ZDPSO_ROW-ROW_NUMBER
* | [--->] IV_EXPECTED_VERSION            TYPE        I(optional)
* | [--->] IT_MEMBERS                     TYPE        TT_MEMBER_VERSIONS(optional)
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD create_row.
    process_group( iv_batch = iv_batch iv_row = iv_row
      iv_expected_version = iv_expected_version it_members = it_members
      iv_simulate = abap_false ).
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>READ_RESPONSE
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [<-()] RV_JSON                        TYPE        STRING
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD read_response.
    SELECT SINGLE created_by FROM zdpso_batch INTO @DATA(lv_owner) WHERE batch_id = @iv_batch.
    IF sy-subrc <> 0 OR lv_owner <> sy-uname.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Batch not found for this user'.
    ENDIF.
    SELECT * FROM zdpso_row INTO TABLE @DATA(lt_rows) WHERE batch_id = @iv_batch ORDER BY row_number.
    SELECT * FROM zdpso_msg INTO TABLE @DATA(lt_msgs) WHERE batch_id = @iv_batch ORDER BY row_number, sequence.
    SELECT * FROM zdpso_draft INTO TABLE @DATA(lt_drafts)
      WHERE batch_id = @iv_batch.
    SELECT row_number FROM zdpso_sched INTO TABLE @DATA(lt_manual)
      WHERE batch_id = @iv_batch.
    SELECT row_number FROM zdpso_ref INTO TABLE @DATA(lt_reserved)
      WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
        AND division = @c_spart AND batch_id = @iv_batch.
    SELECT * FROM zdpso_atp_res INTO TABLE @DATA(lt_atp_results)
      WHERE batch_id = @iv_batch AND result_kind = 'T'.
    SELECT * FROM zdpso_atp_line INTO TABLE @DATA(lt_atp_lines)
      WHERE batch_id = @iv_batch AND result_kind = 'T'.
    SORT lt_atp_lines BY row_number line_no.
    DATA ls_response TYPE ty_response.
    ls_response-batch_id = iv_batch.
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA ls_ui TYPE ty_ui_row.
      CLEAR ls_ui.
      ls_ui = VALUE #( row_number = ls_row-row_number external_order_id = ls_row-external_order_id
        customer = ls_row-customer material = ls_row-material
        quantity = |{ ls_row-quantity NUMBER = RAW }| unit = ls_row-unit
        plant = ls_row-plant status = ls_row-status sales_order = ls_row-sales_order item_number = ls_row-item_number message = ls_row-message ).
      IF ls_row-item_number IS INITIAL.
        ls_row-item_number = '000010'.
        ls_ui-item_number = '000010'.
      ENDIF.
      IF ls_row-requested_date IS NOT INITIAL.
        ls_ui-requested_date = |{ ls_row-requested_date DATE = ISO }|.
      ENDIF.
      READ TABLE lt_drafts INTO DATA(ls_draft) WITH KEY row_number = ls_row-row_number.
      IF sy-subrc = 0.
        ls_ui-draft_available = abap_true.
        ls_ui-data_version = ls_draft-data_version.
        ls_ui-raw_ext_id = ls_draft-raw_ext_id.
        ls_ui-raw_customer = ls_draft-raw_customer.
        ls_ui-raw_material = ls_draft-raw_material.
        ls_ui-raw_qty = ls_draft-raw_qty.
        ls_ui-raw_req_date = ls_draft-raw_req_date.
        ls_ui-raw_plant = ls_draft-raw_plant.
        ls_ui-raw_unit = ls_draft-raw_unit.
        IF ls_row-sales_order IS INITIAL AND
           ( ls_row-status = 'R' OR ls_row-status = 'V' OR ls_row-status = 'E' ).
          ls_ui-can_edit = abap_true.
          ls_ui-edit_note = 'Editable input; use Save & Validate before Create'.
          READ TABLE lt_manual WITH KEY row_number = ls_row-row_number TRANSPORTING NO FIELDS.
          IF sy-subrc = 0.
            ls_ui-edit_note = 'Upload fields editable; manual delivery schedule lines fixed'.
          ENDIF.
          READ TABLE lt_reserved WITH KEY row_number = ls_row-row_number TRANSPORTING NO FIELDS.
          IF sy-subrc = 0.
            CLEAR ls_ui-can_edit.
            ls_ui-edit_note = 'Source reservation exists: reconcile before editing'.
          ENDIF.
        ELSE.
          ls_ui-edit_note = 'Created/reserved/uncertain: read-only'.
        ENDIF.
      ELSE.
        ls_ui-edit_note = 'Old batch without draft: read-only'.
      ENDIF.
      "Use ATP preview only for the SAME saved draft version.
      IF ls_row-status = 'R' AND ls_row-sales_order IS INITIAL AND
         ls_ui-draft_available = abap_true.
        READ TABLE lt_atp_results INTO DATA(ls_atp)
          WITH KEY row_number = ls_row-row_number.
        IF sy-subrc = 0 AND ls_atp-data_version = ls_ui-data_version.
          IF ls_atp-atp_status = 'E'.
            "BAPI ERROR: display Message and RED status, not old ATP numbers.
            ls_ui-atp_status = 'E'.
            ls_ui-message = ls_atp-message.
            CLEAR: ls_ui-confirmed_qty, ls_ui-unconfirmed_qty,
                   ls_ui-atp_date, ls_ui-delivery_plan.
          ELSE.
          ls_ui-confirmed_qty = |{ ls_atp-conf_qty NUMBER = RAW }|.
          ls_ui-unconfirmed_qty = |{ ls_atp-unconf_qty NUMBER = RAW }|.
          ls_ui-atp_unit = ls_atp-unit.
          ls_ui-atp_status = ls_atp-atp_status.
          IF ls_atp-atp_date IS NOT INITIAL.
            ls_ui-atp_date = |{ ls_atp-atp_date DATE = ISO }|.
          ENDIF.
          LOOP AT lt_atp_lines INTO DATA(ls_atp_line)
            WHERE row_number = ls_row-row_number AND
                  data_version = ls_ui-data_version.
            IF ls_atp_line-conf_qty > 0.
              IF ls_ui-delivery_plan IS NOT INITIAL.
                ls_ui-delivery_plan = ls_ui-delivery_plan && `; `.
              ENDIF.
              ls_ui-delivery_plan = ls_ui-delivery_plan &&
                |{ ls_atp_line-sched_date DATE = ISO }: | &&
                |{ ls_atp_line-conf_qty NUMBER = RAW } | &&
                |{ ls_atp_line-unit }|.
            ENDIF.
          ENDLOOP.
          IF ls_ui-delivery_plan IS INITIAL.
            ls_ui-delivery_plan = ls_atp-message.
          ENDIF.
          ENDIF. "ls_atp-atp_status = 'E'
        ENDIF.
      ENDIF.
      "Read persisted ATP results only; this does not run a new ATP check.
      "Each source row maps to its persisted Sales Order item.
      IF ls_row-sales_order IS NOT INITIAL
         AND ( ls_row-status = 'C' OR ls_row-status = 'S' ).
        SELECT SINGLE p~kwmeng, p~vrkme
          FROM vbap AS p
          INNER JOIN vbak AS h ON h~vbeln = p~vbeln
          WHERE p~vbeln = @ls_row-sales_order
            AND p~posnr = @ls_row-item_number
            AND h~vkorg = @c_vkorg
            AND h~vtweg = @c_vtweg
            AND h~spart = @c_spart
          INTO @DATA(ls_so_item).
        IF sy-subrc = 0.
          ls_ui-so_quantity = |{ ls_so_item-kwmeng NUMBER = RAW }|.
          ls_ui-atp_unit = ls_so_item-vrkme.
          SELECT etenr, edatu, bmeng
            FROM vbep
            WHERE vbeln = @ls_row-sales_order
              AND posnr = @ls_row-item_number
            ORDER BY edatu, etenr
            INTO TABLE @DATA(lt_so_sched).
          DATA lv_confirmed TYPE decfloat34.
          DATA lv_unconfirmed TYPE decfloat34.
          DATA lv_so_last_date TYPE dats.
          CLEAR: lv_confirmed, lv_unconfirmed, lv_so_last_date.
          LOOP AT lt_so_sched INTO DATA(ls_so_sched).
            lv_confirmed = lv_confirmed + ls_so_sched-bmeng.
            IF ls_so_sched-bmeng > 0.
              IF ls_so_sched-edatu > lv_so_last_date.
                lv_so_last_date = ls_so_sched-edatu.
              ENDIF.
              IF ls_ui-delivery_plan IS NOT INITIAL.
                ls_ui-delivery_plan = ls_ui-delivery_plan && `; `.
              ENDIF.
              ls_ui-delivery_plan = ls_ui-delivery_plan &&
                |{ ls_so_sched-edatu DATE = ISO }: | &&
                |{ ls_so_sched-bmeng NUMBER = RAW } | &&
                |{ ls_so_item-vrkme }|.
            ENDIF.
          ENDLOOP.
          lv_unconfirmed = ls_so_item-kwmeng - lv_confirmed.
          IF lv_unconfirmed < 0.
            lv_unconfirmed = 0.
          ENDIF.
          ls_ui-confirmed_qty = |{ lv_confirmed NUMBER = RAW }|.
          ls_ui-unconfirmed_qty = |{ lv_unconfirmed NUMBER = RAW }|.
          IF lv_confirmed >= ls_so_item-kwmeng AND
             ls_so_item-kwmeng > 0 AND lv_so_last_date IS NOT INITIAL.
            ls_ui-atp_date = |{ lv_so_last_date DATE = ISO }|.
            "Teacher rule: GREEN only when full quantity is confirmed ON requested date.
            IF lv_so_last_date = ls_row-requested_date.
              ls_ui-atp_status = 'O'.
            ELSEIF lv_so_last_date > ls_row-requested_date.
              ls_ui-atp_status = 'L'.
            ELSE.
              "Full but early does not meet the teacher's exact-date GREEN rule.
              ls_ui-atp_status = 'B'.
            ENDIF.
          ELSEIF lv_confirmed > 0.
            ls_ui-atp_status = 'P'.
          ELSE.
            ls_ui-atp_status = 'N'.
          ENDIF.
          IF ls_ui-delivery_plan IS INITIAL.
            ls_ui-delivery_plan = 'No confirmed delivery date'.
          ENDIF.
        ELSE.
          ls_ui-delivery_plan = 'Sales Order item could not be read'.
        ENDIF.
      ENDIF.
      LOOP AT lt_msgs INTO DATA(ls_msg) WHERE row_number = ls_row-row_number.
        APPEND ls_msg TO ls_ui-messages.
      ENDLOOP.
      APPEND ls_ui TO ls_response-rows.
    ENDLOOP.
    rv_json = /ui2/cl_json=>serialize( data = ls_response
      pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>CHECK_ATP_ROW
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [--->] IV_ROW                         TYPE        ZDPSO_ROW-ROW_NUMBER
* | [--->] IV_EXPECTED_VERSION            TYPE        I
* | [--->] IT_MEMBERS                     TYPE        TT_MEMBER_VERSIONS(optional)
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD check_atp_row.
    process_group( iv_batch = iv_batch iv_row = iv_row
      iv_expected_version = iv_expected_version it_members = it_members
      iv_simulate = abap_true ).
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>DRAFT_TO_ROW
* +-------------------------------------------------------------------------------------------------+
* | [--->] IS_DRAFT                       TYPE        ZDPSO_DRAFT
* | [<-->] CS_ROW                         TYPE        ZDPSO_ROW
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD draft_to_row.
    "Never retain normalized business values from an earlier valid version.
    CLEAR: cs_row-external_order_id, cs_row-customer, cs_row-material,
           cs_row-quantity, cs_row-requested_date, cs_row-plant,
           cs_row-unit, cs_row-sales_order, cs_row-message, cs_row-item_number.
    cs_row-status = 'V'.
    DATA lt_cells TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    lt_cells = VALUE #(
      ( CONV string( is_draft-raw_ext_id ) )
      ( CONV string( is_draft-raw_customer ) )
      ( CONV string( is_draft-raw_material ) )
      ( CONV string( is_draft-raw_qty ) )
      ( CONV string( is_draft-raw_req_date ) )
      ( CONV string( is_draft-raw_plant ) )
      ( CONV string( is_draft-raw_unit ) ) ).
    LOOP AT lt_cells ASSIGNING FIELD-SYMBOL(<cell_text>).
      SHIFT <cell_text> LEFT DELETING LEADING space.
      SHIFT <cell_text> RIGHT DELETING TRAILING space.
    ENDLOOP.
    IF strlen( lt_cells[ 1 ] ) <= 35.
      cs_row-external_order_id = to_upper( lt_cells[ 1 ] ).
    ENDIF.
    TRY.
        IF strlen( lt_cells[ 1 ] ) > 35 OR strlen( lt_cells[ 2 ] ) > 10
           OR strlen( lt_cells[ 3 ] ) > 18 OR strlen( lt_cells[ 6 ] ) > 4
           OR strlen( lt_cells[ 7 ] ) > 3.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
            'Field too long: ExternalOrderId 35, Customer 10, Material 18, Plant 4, Unit 3'.
        ENDIF.
        cs_row-external_order_id = to_upper( lt_cells[ 1 ] ).
        cs_row-plant = to_upper( lt_cells[ 6 ] ).
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
          EXPORTING input = lt_cells[ 2 ] IMPORTING output = cs_row-customer.
        CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
          EXPORTING input = lt_cells[ 3 ] IMPORTING output = cs_row-material
          EXCEPTIONS length_error = 1 OTHERS = 2.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Material: invalid material number'.
        ENDIF.
        FIND REGEX '^[0-9]{1,10}(\.[0-9]{1,3})?$' IN lt_cells[ 4 ].
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
            'Quantity: enter a positive number with decimal dot and at most 3 decimal places'.
        ENDIF.
        cs_row-quantity = lt_cells[ 4 ].
        IF cs_row-quantity <= 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Quantity: must be greater than zero'.
        ENDIF.
        cs_row-requested_date = parse_date( lt_cells[ 5 ] ).
        cs_row-unit = normalize_unit( lt_cells[ 7 ] ).
      CATCH zcx_dp_so_app INTO DATA(lx_parse).
        cs_row-message = lx_parse->detail.
        RETURN.
      CATCH cx_sy_conversion_error INTO DATA(lx_convert).
        cs_row-message = |Invalid numeric/date input: { lx_convert->get_text( ) }|.
        RETURN.
      CATCH cx_sy_arithmetic_error INTO DATA(lx_arith).
        cs_row-message = |Number/date is outside the supported range: { lx_arith->get_text( ) }|.
        RETURN.
    ENDTRY.
    "Reuses all original master-data, source-reference and unit checks.
    validate_row( CHANGING cs_row = cs_row ).
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>UPDATE_ROWS
* +-------------------------------------------------------------------------------------------------+
* | [--->] IS_UPDATE                      TYPE        TY_UPDATE
* | [<-()] RV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD update_rows.
    FIND REGEX '^[A-Fa-f0-9]{32}$' IN is_update-batch_id.
    IF sy-subrc <> 0 OR is_update-rows IS INITIAL OR lines( is_update-rows ) > 500.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid batch or update row count'.
    ENDIF.
    rv_batch = to_upper( is_update-batch_id ).
    SELECT SINGLE created_by FROM zdpso_batch INTO @DATA(lv_owner) WHERE batch_id = @rv_batch.
    IF sy-subrc <> 0 OR lv_owner <> sy-uname.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Batch not found for this user'.
    ENDIF.
    CALL FUNCTION 'ENQUEUE_EZDPSO_ROW'
      EXPORTING mode_zdpso_row = 'E' mandt = sy-mandt batch_id = rv_batch
        row_number = '000000' _scope = '1' _wait = space
      EXCEPTIONS foreign_lock = 1 system_failure = 2 OTHERS = 3.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Batch is being processed; no edits saved'.
    ENDIF.
    TRY.
        SELECT * FROM zdpso_row INTO TABLE @DATA(lt_rows)
          WHERE batch_id = @rv_batch ORDER BY row_number.
        SELECT * FROM zdpso_draft INTO TABLE @DATA(lt_drafts)
          WHERE batch_id = @rv_batch ORDER BY row_number.
        SELECT * FROM zdpso_sched INTO TABLE @DATA(lt_schedules) WHERE batch_id = @rv_batch.
        DATA lt_seen TYPE SORTED TABLE OF zdpso_row-row_number WITH UNIQUE KEY table_line.
        LOOP AT is_update-rows INTO DATA(ls_input).
          FIND REGEX '^[0-9]{1,6}$' IN ls_input-row_number.
          IF sy-subrc <> 0 OR ls_input-row_number = '0'.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid RowNumber'.
          ENDIF.
          DATA(lv_row_number) = CONV zdpso_row-row_number( ls_input-row_number ).
          INSERT lv_row_number INTO TABLE lt_seen.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Row submitted more than once'.
          ENDIF.
          READ TABLE lt_rows ASSIGNING FIELD-SYMBOL(<row>) WITH KEY row_number = lv_row_number.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Upload row not found'.
          ENDIF.
          IF <row>-sales_order IS NOT INITIAL OR
            ( <row>-status <> 'R' AND <row>-status <> 'V' AND <row>-status <> 'E' ).
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Created, replayed or uncertain order items are read-only'.
          ENDIF.
          SELECT SINGLE external_id FROM zdpso_ref INTO @DATA(lv_reserved)
            WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
              AND division = @c_spart AND external_id = @<row>-external_order_id
              AND batch_id = @rv_batch.
          IF sy-subrc = 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Source order is reserved or created; reconcile before editing'.
          ENDIF.
          READ TABLE lt_drafts ASSIGNING FIELD-SYMBOL(<draft>) WITH KEY row_number = lv_row_number.
          IF sy-subrc <> 0 OR ls_input-data_version <= 0 OR
            ls_input-data_version <> <draft>-data_version.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Draft changed or missing; refresh before saving'.
          ENDIF.
          IF strlen( ls_input-external_order_id ) > 255 OR strlen( ls_input-customer ) > 255 OR
             strlen( ls_input-material ) > 255 OR strlen( ls_input-quantity ) > 255 OR
             strlen( ls_input-requested_date ) > 255 OR strlen( ls_input-plant ) > 255 OR
             strlen( ls_input-unit ) > 255.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Each input cell is limited to 255 characters'.
          ENDIF.
          <draft>-raw_ext_id = ls_input-external_order_id.
          <draft>-raw_customer = ls_input-customer.
          <draft>-raw_material = ls_input-material.
          <draft>-raw_qty = ls_input-quantity.
          <draft>-raw_req_date = ls_input-requested_date.
          <draft>-raw_plant = ls_input-plant.
          <draft>-raw_unit = ls_input-unit.
        ENDLOOP.
        "Revalidate the final batch, so correcting one sibling clears group errors.
        "Conservatively bump all editable draft versions and invalidate batch ATP.
        DATA lt_revalidated TYPE SORTED TABLE OF zdpso_row-row_number WITH UNIQUE KEY table_line.
        LOOP AT lt_rows ASSIGNING <row>.
          IF <row>-sales_order IS NOT INITIAL OR
            ( <row>-status <> 'R' AND <row>-status <> 'V' AND <row>-status <> 'E' ).
            CONTINUE.
          ENDIF.
          SELECT SINGLE external_id FROM zdpso_ref INTO @lv_reserved
            WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
              AND division = @c_spart AND external_id = @<row>-external_order_id
              AND batch_id = @rv_batch.
          IF sy-subrc = 0. CONTINUE. ENDIF.
          READ TABLE lt_drafts ASSIGNING <draft> WITH KEY row_number = <row>-row_number.
          IF sy-subrc <> 0. CONTINUE. ENDIF.
          IF <draft>-data_version >= 2147483647.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Draft version limit reached'.
          ENDIF.
          <draft>-data_version = <draft>-data_version + 1.
          <draft>-changed_by = sy-uname.
          GET TIME STAMP FIELD <draft>-changed_at.
          draft_to_row( EXPORTING is_draft = <draft> CHANGING cs_row = <row> ).
          DATA lv_total TYPE decfloat34.
          DATA lv_count TYPE i.
          CLEAR: lv_total, lv_count.
          LOOP AT lt_schedules ASSIGNING FIELD-SYMBOL(<schedule>) WHERE row_number = <row>-row_number.
            lv_total = lv_total + <schedule>-req_qty.
            lv_count = lv_count + 1.
            IF <row>-status = 'R'.
              <schedule>-unit = <row>-unit.
              IF <schedule>-req_qty <= 0 OR <schedule>-req_date < sy-datum.
                <row>-status = 'V'.
                <row>-message = 'Invalid manual delivery schedule'.
              ENDIF.
            ENDIF.
          ENDLOOP.
          IF lv_count > 0 AND lv_total <> <row>-quantity AND <row>-status = 'R'.
            <row>-status = 'V'.
            <row>-message = 'Requested quantity must equal this item manual schedule total'.
          ENDIF.
          GET TIME STAMP FIELD <row>-updated_at.
          INSERT <row>-row_number INTO TABLE lt_revalidated.
        ENDLOOP.
        validate_groups( EXPORTING it_schedules = lt_schedules CHANGING ct_rows = lt_rows ).
        LOOP AT lt_revalidated INTO DATA(lv_save_row).
          READ TABLE lt_rows INTO DATA(ls_save) WITH KEY row_number = lv_save_row.
          READ TABLE lt_drafts INTO DATA(ls_save_draft) WITH KEY row_number = lv_save_row.
          UPDATE zdpso_row FROM @ls_save.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save revalidated item'.
          ENDIF.
          UPDATE zdpso_draft FROM @ls_save_draft.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save draft'.
          ENDIF.
          LOOP AT lt_schedules INTO DATA(ls_save_schedule) WHERE row_number = lv_save_row.
            UPDATE zdpso_sched FROM @ls_save_schedule.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save schedule unit'.
            ENDIF.
          ENDLOOP.
          DELETE FROM zdpso_msg WHERE batch_id = @rv_batch AND row_number = @lv_save_row.
        ENDLOOP.
        DELETE FROM zdpso_atp_res WHERE batch_id = @rv_batch AND result_kind = 'T'.
        DELETE FROM zdpso_atp_line WHERE batch_id = @rv_batch AND result_kind = 'T'.
        COMMIT WORK AND WAIT.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Save outcome not confirmed; refresh before retrying'.
        ENDIF.
      CATCH cx_root INTO DATA(lx_update).
        ROLLBACK WORK.
        CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
          EXPORTING mandt = sy-mandt batch_id = rv_batch row_number = '000000' _scope = '1'.
        IF lx_update IS INSTANCE OF zcx_dp_so_app.
          DATA(lx_app) = CAST zcx_dp_so_app( lx_update ).
          RAISE EXCEPTION lx_app.
        ENDIF.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = lx_update->get_text( ).
    ENDTRY.
    CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
      EXPORTING mandt = sy-mandt batch_id = rv_batch row_number = '000000' _scope = '1'.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>DELETE_ROW
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [--->] IV_ROW                         TYPE        ZDPSO_ROW-ROW_NUMBER
* | [--->] IV_EXPECTED_VERSION            TYPE        I
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD delete_row.
    "Security: owner, lock, state, optional draft version and source reservation.
    SELECT SINGLE created_by FROM zdpso_batch INTO @DATA(lv_owner)
      WHERE batch_id = @iv_batch.
    IF sy-subrc <> 0 OR lv_owner <> sy-uname.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Batch not found for this user'.
    ENDIF.
    CALL FUNCTION 'ENQUEUE_EZDPSO_ROW'
      EXPORTING mandt = sy-mandt batch_id = iv_batch row_number = '000000'
        _scope = '1' _wait = space
      EXCEPTIONS foreign_lock = 1 system_failure = 2 OTHERS = 3.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Row is locked. Please refresh and retry later.' .
    ENDIF.
    TRY.
        SELECT SINGLE * FROM zdpso_row INTO @DATA(ls_delete)
          WHERE batch_id = @iv_batch AND row_number = @iv_row.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'The selected row no longer exists. Refresh the list.' .
        ENDIF.
        "Never delete a Sales Order or a row with an uncertain creation outcome.
        IF ls_delete-sales_order IS NOT INITIAL OR
           ls_delete-status = 'C' OR ls_delete-status = 'S'.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Deletion blocked: this row has a created Sales Order.'.
        ENDIF.
        IF ls_delete-status = 'P'.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Deletion blocked: uncertain creation must be reconciled first.'.
        ENDIF.
        IF ls_delete-status <> 'R' AND ls_delete-status <> 'V' AND
           ls_delete-status <> 'E'.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Deletion blocked: row status is not safe to delete.'.
        ENDIF.

        "If a draft exists, strictly check its current version.
        "Legacy history rows may have no ZDPSO_DRAFT and version 0.
        "They can be removed after the same lock / owner / reference checks.
        SELECT SINGLE data_version FROM zdpso_draft INTO @DATA(lv_current_version)
          WHERE batch_id = @iv_batch AND row_number = @iv_row.
        IF sy-subrc = 0.
          IF iv_expected_version <= 0 OR
             lv_current_version <> iv_expected_version.
            RAISE EXCEPTION TYPE zcx_dp_so_app
              EXPORTING iv_detail = 'Draft has changed; refresh before deleting.'.
          ENDIF.
        ELSEIF iv_expected_version <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Draft is missing; refresh before deleting.'.
        ENDIF.
        SELECT SINGLE batch_id FROM zdpso_ref INTO @DATA(lv_reserved_batch)
          WHERE batch_id = @iv_batch AND row_number = @iv_row.
        IF sy-subrc = 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Source reference is reserved. Do not delete this row.' .
        ENDIF.
        "Remove only related APP1 records; no VBAK/VBAP/VBEP or PO data is touched.
        DELETE FROM zdpso_atp_line WHERE batch_id = @iv_batch AND row_number = @iv_row.
        DELETE FROM zdpso_atp_res WHERE batch_id = @iv_batch AND row_number = @iv_row.
        DELETE FROM zdpso_msg WHERE batch_id = @iv_batch AND row_number = @iv_row.
        DELETE FROM zdpso_sched WHERE batch_id = @iv_batch AND row_number = @iv_row.
        DELETE FROM zdpso_draft WHERE batch_id = @iv_batch AND row_number = @iv_row.
        DELETE FROM zdpso_row WHERE batch_id = @iv_batch AND row_number = @iv_row.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = 'Deletion did not complete. The transaction was rolled back.' .
        ENDIF.
        "Remove the empty batch header; the GUI receives an empty result.
        SELECT SINGLE row_number FROM zdpso_row INTO @DATA(lv_remaining_row)
          WHERE batch_id = @iv_batch.
        IF sy-subrc <> 0.
          DELETE FROM zdpso_batch WHERE batch_id = @iv_batch.
        ENDIF.
        DELETE FROM zdpso_atp_res WHERE batch_id = @iv_batch AND result_kind = 'T'.
        DELETE FROM zdpso_atp_line WHERE batch_id = @iv_batch AND result_kind = 'T'.
        COMMIT WORK AND WAIT.
      CATCH zcx_dp_so_app INTO DATA(lx_del).
        ROLLBACK WORK.
        CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
          EXPORTING mandt = sy-mandt batch_id = iv_batch
            row_number = '000000' _scope = '1'.
        RAISE EXCEPTION lx_del.
      CATCH cx_sy_open_sql_db INTO DATA(lx_sql).
        ROLLBACK WORK.
        CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
          EXPORTING mandt = sy-mandt batch_id = iv_batch
            row_number = '000000' _scope = '1'.
        RAISE EXCEPTION TYPE zcx_dp_so_app
          EXPORTING iv_detail = |Could not delete APP1 draft row: { lx_sql->get_text( ) }|.
    ENDTRY.
    CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
      EXPORTING mandt = sy-mandt batch_id = iv_batch
        row_number = '000000' _scope = '1'.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>NORMALIZE_UNIT
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_TEXT                        TYPE        STRING
* | [<-()] RV_UNIT                        TYPE        MEINS
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD normalize_unit.
    DATA(lv_text) = to_upper( iv_text ).
    SHIFT lv_text LEFT DELETING LEADING space.
    SHIFT lv_text RIGHT DELETING TRAILING space.
    IF lv_text IS INITIAL.
      RETURN. "Blank means the material base unit, resolved by validation.
    ENDIF.
    IF strlen( lv_text ) > 3.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = 'Unit: maximum 3 characters; enter the English SAP unit code'.
    ENDIF.
    CALL FUNCTION 'CONVERSION_EXIT_CUNIT_INPUT'
      EXPORTING input = lv_text language = 'E'
      IMPORTING output = rv_unit
      EXCEPTIONS unit_not_found = 1 OTHERS = 2.
    IF sy-subrc <> 0 OR rv_unit IS INITIAL.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail =
          |Unit { lv_text } is unknown in English. Check MM03 Units of Measure, or leave Unit blank for the base unit|.
    ENDIF.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>ORDER_FINGERPRINT
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_ROWS                        TYPE        TT_ROWS
* | [--->] IT_SCHEDULES                   TYPE        TT_SCHED
* | [<-()] RV_FINGERPRINT                 TYPE        STRING
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD order_fingerprint.
    "Compare a complete ordered request, including manual schedules.
    TYPES: BEGIN OF ty_line,
             sched_line TYPE zdpso_sched-sched_line,
             req_date TYPE dats,
             req_qty TYPE zdpso_row-quantity,
             unit TYPE zdpso_row-unit,
           END OF ty_line,
           tt_lines TYPE STANDARD TABLE OF ty_line WITH EMPTY KEY,
           BEGIN OF ty_item,
             customer TYPE zdpso_row-customer,
             material TYPE zdpso_row-material,
             quantity TYPE zdpso_row-quantity,
             unit TYPE zdpso_row-unit,
             requested_date TYPE dats,
             plant TYPE zdpso_row-plant,
             part_dlv TYPE zdpso_row-part_dlv,
             schedules TYPE tt_lines,
           END OF ty_item.
    DATA lt_items TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.
    DATA(lt_rows) = it_rows.
    SORT lt_rows BY row_number.
    DATA(lt_schedules) = it_schedules.
    SORT lt_schedules BY row_number sched_line.
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(ls_item) = VALUE ty_item(
        customer = ls_row-customer material = ls_row-material
        quantity = ls_row-quantity unit = ls_row-unit
        requested_date = ls_row-requested_date plant = ls_row-plant
        part_dlv = ls_row-part_dlv ).
      LOOP AT lt_schedules INTO DATA(ls_schedule)
        WHERE row_number = ls_row-row_number.
        APPEND VALUE #( sched_line = ls_schedule-sched_line
          req_date = ls_schedule-req_date req_qty = ls_schedule-req_qty
          unit = ls_schedule-unit ) TO ls_item-schedules.
      ENDLOOP.
      IF ls_item-schedules IS INITIAL.
        APPEND VALUE #( sched_line = '0001' req_date = ls_row-requested_date
          req_qty = ls_row-quantity unit = ls_row-unit ) TO ls_item-schedules.
      ENDIF.
      APPEND ls_item TO lt_items.
    ENDLOOP.
    rv_fingerprint = /ui2/cl_json=>serialize( data = lt_items ).
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>PROCESS_GROUP
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [--->] IV_ROW                         TYPE        ZDPSO_ROW-ROW_NUMBER
* | [--->] IV_EXPECTED_VERSION            TYPE        I
* | [--->] IT_MEMBERS                     TYPE        TT_MEMBER_VERSIONS
* | [--->] IV_SIMULATE                    TYPE        ABAP_BOOL
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD process_group.
    "Serialize a batch across edits/deletes/creation. Scope 1 survives commits.
    CALL FUNCTION 'ENQUEUE_EZDPSO_ROW'
      EXPORTING mode_zdpso_row = 'E' mandt = sy-mandt batch_id = iv_batch
        row_number = '000000' _scope = '1' _wait = space
      EXCEPTIONS foreign_lock = 1 system_failure = 2 OTHERS = 3.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Batch is being processed; refresh before trying again'.
    ENDIF.
    DATA lv_external TYPE zdpso_row-external_order_id.
    DATA lv_ref_locked TYPE abap_bool.
    DATA lv_intent TYPE abap_bool.
    DATA lt_group TYPE tt_rows.
    TRY.
        SELECT SINGLE * FROM zdpso_row INTO @DATA(ls_selected)
          WHERE batch_id = @iv_batch AND row_number = @iv_row.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Upload row not found'.
        ENDIF.
        lv_external = ls_selected-external_order_id.
        IF lv_external IS INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'ExternalOrderId is required'.
        ENDIF.
        CALL FUNCTION 'ENQUEUE_EZDPSO_REF'
          EXPORTING mode_zdpso_ref = 'E' mandt = sy-mandt sales_org = c_vkorg
            distr_channel = c_vtweg division = c_spart external_id = lv_external
            _scope = '1' _wait = space
          EXCEPTIONS foreign_lock = 1 system_failure = 2 OTHERS = 3.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Source order is being processed in another session'.
        ENDIF.
        lv_ref_locked = abap_true.
        SELECT * FROM zdpso_row INTO TABLE @lt_group
          WHERE batch_id = @iv_batch AND external_order_id = @lv_external
          ORDER BY row_number.
        IF lt_group IS INITIAL.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'No order items found'.
        ENDIF.
        "Old parser versions could leave EXTERNAL_ORDER_ID empty on an invalid
        "sibling. Do not silently omit that item from a complete-order request.
        SELECT row_number, raw_ext_id FROM zdpso_draft INTO TABLE @DATA(lt_raw_members)
          WHERE batch_id = @iv_batch.
        LOOP AT lt_raw_members INTO DATA(ls_raw_member).
          DATA(lv_raw_id) = CONV string( ls_raw_member-raw_ext_id ).
          SHIFT lv_raw_id LEFT DELETING LEADING space.
          SHIFT lv_raw_id RIGHT DELETING TRAILING space.
          lv_raw_id = to_upper( lv_raw_id ).
          IF lv_raw_id <> lv_external. CONTINUE. ENDIF.
          READ TABLE lt_group WITH KEY row_number = ls_raw_member-row_number TRANSPORTING NO FIELDS.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
              'An invalid legacy draft belongs to this source order. Validate or re-upload all items before processing'.
          ENDIF.
        ENDLOOP.
        "Already-created rows return their existing result, without a BAPI retry.
        IF ls_selected-sales_order IS NOT INITIAL AND
          ( ls_selected-status = 'C' OR ls_selected-status = 'S' ).
          LOOP AT lt_group INTO DATA(ls_created_check).
            IF ls_created_check-sales_order <> ls_selected-sales_order OR
              ( ls_created_check-status <> 'C' AND ls_created_check-status <> 'S' ).
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Mixed created/uncreated order; reconcile the original outcome'.
            ENDIF.
          ENDLOOP.
        ELSE.
          verify_members( it_rows = lt_group it_members = it_members
            iv_expected_version = iv_expected_version ).
          LOOP AT lt_group INTO DATA(ls_state).
            IF ls_state-sales_order IS NOT INITIAL OR
              ( ls_state-status <> 'R' AND ls_state-status <> 'E' ).
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
                'Every item must be Ready or safely Failed; correct invalid items and reconcile uncertain results first'.
            ENDIF.
          ENDLOOP.
          SELECT SINGLE * FROM zdpso_ref INTO @DATA(ls_existing_ref)
            WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
              AND division = @c_spart AND external_id = @lv_external.
          IF sy-subrc = 0.
            "REFRESH/UPLOAD performs whole-order replay comparison; never retry here.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
              'Source reference already exists; refresh or re-upload the complete order. Do not recreate an uncertain result'.
          ENDIF.
          SELECT * FROM zdpso_sched INTO TABLE @DATA(lt_manual)
            WHERE batch_id = @iv_batch ORDER BY row_number, sched_line.
          DATA lv_number TYPE i.
          DATA lv_bad TYPE abap_bool.
          CLEAR: lv_number, lv_bad.
          LOOP AT lt_group ASSIGNING FIELD-SYMBOL(<row>).
            lv_number = lv_number + 10.
            <row>-item_number = lv_number.
            validate_row( CHANGING cs_row = <row> ).
            IF <row>-customer <> ls_selected-customer.
              <row>-status = 'V'.
              <row>-message = 'All items of one order must have the same Customer'.
            ENDIF.
            DATA lv_sum TYPE decfloat34.
            DATA lv_count TYPE i.
            DATA lv_previous TYPE zdpso_sched-sched_line.
            CLEAR: lv_sum, lv_count, lv_previous.
            LOOP AT lt_manual INTO DATA(ls_manual_check) WHERE row_number = <row>-row_number.
              lv_count = lv_count + 1.
              lv_sum = lv_sum + ls_manual_check-req_qty.
              IF ls_manual_check-sched_line IS INITIAL OR
                 ls_manual_check-sched_line = lv_previous OR
                 ls_manual_check-req_qty <= 0 OR
                 ls_manual_check-req_date < sy-datum OR
                 ls_manual_check-unit <> <row>-unit.
                <row>-status = 'V'.
                <row>-message = 'Invalid requested schedule: inspect line, date, quantity and unit'.
              ENDIF.
              lv_previous = ls_manual_check-sched_line.
            ENDLOOP.
            IF lv_count > 0 AND lv_sum <> <row>-quantity.
              <row>-status = 'V'.
              <row>-message = 'Manual schedule total must equal this item quantity'.
            ENDIF.
            IF <row>-status <> 'R'. lv_bad = abap_true. ENDIF.
            GET TIME STAMP FIELD <row>-updated_at.
            UPDATE zdpso_row FROM @<row>.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save validated order item'.
            ENDIF.
          ENDLOOP.
          IF lv_bad = abap_true.
            LOOP AT lt_group INTO DATA(ls_invalid_atp).
              DELETE FROM zdpso_atp_res WHERE batch_id = @iv_batch
                AND row_number = @ls_invalid_atp-row_number AND result_kind = 'T'.
              DELETE FROM zdpso_atp_line WHERE batch_id = @iv_batch
                AND row_number = @ls_invalid_atp-row_number AND result_kind = 'T'.
            ENDLOOP.
            COMMIT WORK AND WAIT.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
              'At least one item failed validation. No SO created; refresh and correct the complete order'.
          ENDIF.
          IF iv_simulate = abap_true.
            COMMIT WORK AND WAIT.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save validated item mapping'.
            ENDIF.
            DATA lt_atp TYPE tt_atp_schedule.
            DATA lv_sim_error TYPE string.
            TRY.
                lt_atp = simulate_group( it_rows = lt_group it_schedules = lt_manual ).
                "Discard transient BAPI context; no SO was created.
                CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
                save_group_atp( it_rows = lt_group it_schedule = lt_atp ).
              CATCH zcx_dp_so_app INTO DATA(lx_sim).
                CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
                lv_sim_error = lx_sim->detail.
                CLEAR lt_atp.
                save_group_atp( it_rows = lt_group it_schedule = lt_atp iv_error = lv_sim_error ).
            ENDTRY.
          ELSE.
            DATA ls_head TYPE bapisdhd1.
            DATA ls_headx TYPE bapisdhd1x.
            DATA lt_items TYPE STANDARD TABLE OF bapisditm WITH DEFAULT KEY.
            DATA lt_itemsx TYPE STANDARD TABLE OF bapisditmx WITH DEFAULT KEY.
            DATA lt_partners TYPE STANDARD TABLE OF bapiparnr WITH EMPTY KEY.
            DATA lt_sched TYPE STANDARD TABLE OF bapischdl WITH DEFAULT KEY.
            DATA lt_schedx TYPE STANDARD TABLE OF bapischdlx WITH DEFAULT KEY.
            DATA lt_return TYPE tt_returns.
            READ TABLE lt_group INDEX 1 INTO DATA(ls_anchor).
            ls_head = VALUE #( doc_type = c_auart sales_org = c_vkorg
              distr_chan = c_vtweg division = c_spart req_date_h = ls_anchor-requested_date
              purch_no_c = lv_external ).
            ls_headx = VALUE #( updateflag = 'I' doc_type = 'X' sales_org = 'X'
              distr_chan = 'X' division = 'X' req_date_h = 'X' purch_no_c = 'X' ).
            APPEND VALUE #( partn_role = 'AG' partn_numb = ls_anchor-customer ) TO lt_partners.
            LOOP AT lt_group INTO DATA(ls_build).
              IF ls_build-requested_date < ls_head-req_date_h.
                ls_head-req_date_h = ls_build-requested_date.
              ENDIF.
              APPEND VALUE #( itm_number = ls_build-item_number material = ls_build-material
                plant = ls_build-plant target_qty = ls_build-quantity
                sales_unit = ls_build-unit part_dlv = ls_build-part_dlv ) TO lt_items.
              APPEND VALUE #( itm_number = ls_build-item_number updateflag = 'I'
                material = 'X' plant = 'X' target_qty = 'X' sales_unit = 'X' part_dlv = 'X' ) TO lt_itemsx.
              DATA(lv_has_schedule) = abap_false.
              LOOP AT lt_manual INTO DATA(ls_schedule) WHERE row_number = ls_build-row_number.
                lv_has_schedule = abap_true.
                APPEND VALUE #( itm_number = ls_build-item_number sched_line = ls_schedule-sched_line
                  req_date = ls_schedule-req_date req_qty = ls_schedule-req_qty ) TO lt_sched.
                APPEND VALUE #( itm_number = ls_build-item_number sched_line = ls_schedule-sched_line
                  updateflag = 'I' req_date = 'X' req_qty = 'X' ) TO lt_schedx.
              ENDLOOP.
              IF lv_has_schedule = abap_false.
                APPEND VALUE #( itm_number = ls_build-item_number sched_line = '0001'
                  req_date = ls_build-requested_date req_qty = ls_build-quantity ) TO lt_sched.
                APPEND VALUE #( itm_number = ls_build-item_number sched_line = '0001'
                  updateflag = 'I' req_date = 'X' req_qty = 'X' ) TO lt_schedx.
              ENDIF.
            ENDLOOP.
            "Durable intent covers ALL items before the real BAPI can run.
            DATA(ls_intent) = VALUE zdpso_ref( mandt = sy-mandt sales_org = c_vkorg
              distr_channel = c_vtweg division = c_spart external_id = lv_external
              batch_id = iv_batch row_number = ls_anchor-row_number ).
            INSERT zdpso_ref FROM @ls_intent.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot reserve source order'.
            ENDIF.
            LOOP AT lt_group ASSIGNING <row>.
              <row>-status = 'P'.
              <row>-message = 'Order creation in progress or uncertain; do not recreate automatically'.
              UPDATE zdpso_row FROM @<row>.
              IF sy-subrc <> 0.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot reserve all order items'.
              ENDIF.
            ENDLOOP.
            lv_intent = abap_true.
            COMMIT WORK AND WAIT.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Reservation commit uncertain; reconcile before retrying'.
            ENDIF.
            CALL FUNCTION 'BAPI_SALESORDER_CREATEFROMDAT2'
              EXPORTING order_header_in = ls_head order_header_inx = ls_headx testrun = 'X'
              TABLES return = lt_return order_items_in = lt_items order_items_inx = lt_itemsx
                order_partners = lt_partners order_schedules_in = lt_sched order_schedules_inx = lt_schedx.
            DATA lv_failed TYPE abap_bool.
            DATA lv_summary TYPE string.
            CLEAR: lv_failed, lv_summary.
            LOOP AT lt_return INTO DATA(ls_preflight).
              IF ls_preflight-type CA 'EAX'. lv_failed = abap_true. ENDIF.
              lv_summary = lv_summary && |{ ls_preflight-type } { ls_preflight-id }-{ ls_preflight-number }: { ls_preflight-message }; |.
            ENDLOOP.
            CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
            DATA lv_so TYPE vbeln_va.
            IF lv_failed = abap_false.
              CLEAR: lt_return, lv_so, lv_summary.
              CALL FUNCTION 'BAPI_SALESORDER_CREATEFROMDAT2'
                EXPORTING order_header_in = ls_head order_header_inx = ls_headx
                IMPORTING salesdocument = lv_so
                TABLES return = lt_return order_items_in = lt_items order_items_inx = lt_itemsx
                  order_partners = lt_partners order_schedules_in = lt_sched order_schedules_inx = lt_schedx.
              LOOP AT lt_return INTO DATA(ls_return).
                IF ls_return-type CA 'EAX'. lv_failed = abap_true. ENDIF.
                lv_summary = lv_summary && |{ ls_return-type } { ls_return-id }-{ ls_return-number }: { ls_return-message }; |.
              ENDLOOP.
              IF lv_so IS INITIAL. lv_failed = abap_true. ENDIF.
            ENDIF.
            DATA lt_messages TYPE zdpso_msg_tt.
            LOOP AT lt_group INTO DATA(ls_message_row).
              LOOP AT lt_return INTO DATA(ls_bapi_msg).
                APPEND VALUE #( mandt = sy-mandt batch_id = iv_batch
                  row_number = ls_message_row-row_number sequence = sy-tabix
                  msg_type = ls_bapi_msg-type msg_id = ls_bapi_msg-id
                  msg_number = ls_bapi_msg-number message = ls_bapi_msg-message
                  bapi_parameter = ls_bapi_msg-parameter bapi_row = ls_bapi_msg-row
                  field = ls_bapi_msg-field ) TO lt_messages.
              ENDLOOP.
            ENDLOOP.
            IF lv_failed = abap_true.
              CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
              IF lv_summary IS INITIAL. lv_summary = 'BAPI did not return a Sales Order'. ENDIF.
              LOOP AT lt_group ASSIGNING <row>.
                <row>-status = 'E'.
                <row>-message = lv_summary.
                GET TIME STAMP FIELD <row>-updated_at.
                UPDATE zdpso_row FROM @<row>.
                IF sy-subrc <> 0.
                  RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save rejected order result'.
                ENDIF.
                DELETE FROM zdpso_msg WHERE batch_id = @iv_batch AND row_number = @<row>-row_number.
              ENDLOOP.
              IF lt_messages IS NOT INITIAL.
                INSERT zdpso_msg FROM TABLE @lt_messages.
                IF sy-subrc <> 0.
                  RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save BAPI messages'.
                ENDIF.
              ENDIF.
              "Release only a known rejected/rolled-back intent owned by this group.
              DELETE FROM zdpso_ref WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
                AND division = @c_spart AND external_id = @lv_external
                AND batch_id = @iv_batch AND row_number = @ls_anchor-row_number AND sales_order = @space.
              IF sy-subrc <> 0.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot release rejected order reservation; reconcile'.
              ENDIF.
              COMMIT WORK AND WAIT.
              IF sy-subrc <> 0.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Failure save uncertain; refresh before retrying'.
              ENDIF.
              lv_intent = abap_false.
            ELSE.
              DATA lt_finalize TYPE zdpso_row_tt.
              LOOP AT lt_group INTO DATA(ls_success).
                ls_success-status = 'C'.
                ls_success-sales_order = lv_so.
                ls_success-message = lv_summary.
                GET TIME STAMP FIELD ls_success-updated_at.
                APPEND ls_success TO lt_finalize.
              ENDLOOP.
              CALL FUNCTION 'Z_DP_SO_FINALIZE_MULTI' IN UPDATE TASK
                EXPORTING it_rows = lt_finalize it_messages = lt_messages.
              DATA ls_commit TYPE bapiret2.
              CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
                EXPORTING wait = 'X' IMPORTING return = ls_commit.
              IF ls_commit-type CA 'EAX'.
                RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
                  |SO { lv_so } commit uncertain. Check SM13 and VA03; do not recreate|.
              ENDIF.
              LOOP AT lt_finalize INTO ls_success.
                SELECT SINGLE sales_order FROM zdpso_row INTO @DATA(lv_saved)
                  WHERE batch_id = @iv_batch AND row_number = @ls_success-row_number AND status = 'C'.
                IF sy-subrc <> 0 OR lv_saved <> lv_so.
                  RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
                    |SO { lv_so } was not confirmed for every item. Check SM13 and VA03; do not recreate|.
                ENDIF.
              ENDLOOP.
              lv_intent = abap_false.
            ENDIF.
          ENDIF.
        ENDIF.
      CATCH cx_root INTO DATA(lx_group).
        ROLLBACK WORK.
        "Any durable P reservation survives unexpected errors for reconciliation.
        IF lv_ref_locked = abap_true.
          CALL FUNCTION 'DEQUEUE_EZDPSO_REF'
            EXPORTING mandt = sy-mandt sales_org = c_vkorg distr_channel = c_vtweg
              division = c_spart external_id = lv_external _scope = '1'.
        ENDIF.
        CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
          EXPORTING mandt = sy-mandt batch_id = iv_batch row_number = '000000' _scope = '1'.
        DATA lv_detail TYPE string.
        IF lx_group IS INSTANCE OF zcx_dp_so_app.
          DATA(lx_app) = CAST zcx_dp_so_app( lx_group ).
          lv_detail = lx_app->detail.
        ELSE.
          lv_detail = lx_group->get_text( ).
        ENDIF.
        IF lv_intent = abap_true.
          lv_detail = |{ lv_detail } Source reservation retained; inspect the original batch and SM13 before retrying.|.
        ENDIF.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = lv_detail.
    ENDTRY.
    IF lv_ref_locked = abap_true.
      CALL FUNCTION 'DEQUEUE_EZDPSO_REF'
        EXPORTING mandt = sy-mandt sales_org = c_vkorg distr_channel = c_vtweg
          division = c_spart external_id = lv_external _scope = '1'.
    ENDIF.
    CALL FUNCTION 'DEQUEUE_EZDPSO_ROW'
      EXPORTING mandt = sy-mandt batch_id = iv_batch row_number = '000000' _scope = '1'.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>RECONFIRM_ATP_BATCH
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_BATCH                       TYPE        ZDPSO_BATCH-BATCH_ID
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
METHOD reconfirm_atp_batch.

  "1. Verify APP1 batch ownership
  SELECT SINGLE created_by FROM zdpso_batch
    WHERE batch_id = @iv_batch
    INTO @DATA(lv_owner).
  IF sy-subrc <> 0 OR lv_owner <> sy-uname.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = 'Batch not found for this user'.
  ENDIF.

  "2. Sales Order change authorization
  AUTHORITY-CHECK OBJECT 'V_VBAK_VKO'
    ID 'ACTVT' FIELD '02' ID 'VKORG' FIELD c_vkorg
    ID 'VTWEG' FIELD c_vtweg ID 'SPART' FIELD c_spart.
  IF sy-subrc <> 0.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = 'Missing Sales Order change authorization'.
  ENDIF.

  "3. Created APP1 rows of this batch
  SELECT * FROM zdpso_row
    WHERE batch_id = @iv_batch AND status = 'C' AND sales_order <> @space
    INTO TABLE @DATA(lt_rows).
  IF lt_rows IS INITIAL.
    RETURN.
  ENDIF.

  "4. One entry per Sales Order, FIFO by earliest requested date
  TYPES: BEGIN OF ty_order,
           req_date TYPE dats,
           vbeln    TYPE vbak-vbeln,
         END OF ty_order.
  DATA lt_orders TYPE STANDARD TABLE OF ty_order WITH EMPTY KEY.
  LOOP AT lt_rows INTO DATA(ls_collect).
    READ TABLE lt_orders ASSIGNING FIELD-SYMBOL(<order>)
      WITH KEY vbeln = ls_collect-sales_order.
    IF sy-subrc <> 0.
      APPEND VALUE #( req_date = ls_collect-requested_date
        vbeln = ls_collect-sales_order ) TO lt_orders.
    ELSEIF ls_collect-requested_date < <order>-req_date.
      <order>-req_date = ls_collect-requested_date.
    ENDIF.
  ENDLOOP.
  SORT lt_orders BY req_date vbeln.

  DATA lv_err_count TYPE i.
  DATA lv_err_text TYPE string.

  "5. Process each Sales Order in its own LUW
  LOOP AT lt_orders INTO DATA(ls_order).
    DATA(lv_order) = ls_order-vbeln.
    TRY.
        SELECT SINGLE auart, vkorg, vtweg, spart FROM vbak
          WHERE vbeln = @lv_order
          INTO @DATA(ls_header).
        IF sy-subrc <> 0
           OR ls_header-auart <> c_auart OR ls_header-vkorg <> c_vkorg
           OR ls_header-vtweg <> c_vtweg OR ls_header-spart <> c_spart.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = |SO { lv_order } is outside APP1 scope|.
        ENDIF.

        DATA lt_posnr TYPE tdt_posnr.
        CLEAR lt_posnr.

        LOOP AT lt_rows INTO DATA(ls_row) WHERE sales_order = lv_order.
          SELECT SINGLE sales_order FROM zdpso_ref
            WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
              AND division = @c_spart
              AND external_id = @ls_row-external_order_id
              AND batch_id = @iv_batch AND sales_order = @lv_order
            INTO @DATA(lv_ref_so).
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zcx_dp_so_app
              EXPORTING iv_detail = |SO { lv_order }: APP1 source reference mismatch|.
          ENDIF.

          SELECT SINGLE matnr, werks, kwmeng, abgru FROM vbap
            WHERE vbeln = @lv_order AND posnr = @ls_row-item_number
            INTO @DATA(ls_item).
          IF sy-subrc <> 0 OR ls_item-matnr <> ls_row-material
             OR ls_item-werks <> ls_row-plant.
            RAISE EXCEPTION TYPE zcx_dp_so_app
              EXPORTING iv_detail = |SO { lv_order }: item { ls_row-item_number } mismatch|.
          ENDIF.

          "Skip rejected items
          IF ls_item-abgru IS NOT INITIAL.
            CONTINUE.
          ENDIF.

          "Skip items that already have a delivery
          SELECT SINGLE vbeln FROM lips
            WHERE vgbel = @lv_order AND vgpos = @ls_row-item_number
            INTO @DATA(lv_delivery).
          IF sy-subrc = 0.
            CONTINUE.
          ENDIF.

          "Only items not fully confirmed
          DATA lv_confirmed TYPE vbep-bmeng.
          CLEAR lv_confirmed.
          SELECT SUM( bmeng ) FROM vbep
            WHERE vbeln = @lv_order AND posnr = @ls_row-item_number
            INTO @lv_confirmed.
          IF ls_item-kwmeng > lv_confirmed.
            READ TABLE lt_posnr WITH KEY table_line = ls_row-item_number
              TRANSPORTING NO FIELDS.
            IF sy-subrc <> 0.
              INSERT ls_row-item_number INTO TABLE lt_posnr.
            ENDIF.
          ENDIF.
        ENDLOOP.

        IF lt_posnr IS INITIAL.
          CONTINUE. "Nothing outstanding on this SO
        ENDIF.

        DATA lt_messages TYPE tdt_sdoc_msg.
        DATA lv_saved TYPE flag.
        CLEAR: lt_messages, lv_saved.

        CALL FUNCTION 'SD_SALES_DOC_CHECK_ATP'
          EXPORTING
            iv_vbeln              = lv_order
            it_posnr              = lt_posnr
            iv_no_commit          = abap_true
            iv_no_authority_check = space
          IMPORTING
            et_messages           = lt_messages
            ev_saved              = lv_saved.

        LOOP AT lt_messages INTO DATA(ls_msg) WHERE msgty CA 'EAX'.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = |ATP { lv_order }: { ls_msg-msgtxt }|.
        ENDLOOP.

        IF lv_saved <> abap_true.
          RAISE EXCEPTION TYPE zcx_dp_so_app
            EXPORTING iv_detail = |ATP save failed for SO { lv_order }|.
        ENDIF.

        COMMIT WORK AND WAIT.

      CATCH zcx_dp_so_app INTO DATA(lx_order).
        ROLLBACK WORK. "Discard only this SO; continue with the next one
        lv_err_count = lv_err_count + 1.
        IF lv_err_text IS INITIAL.
          lv_err_text = lx_order->detail.
        ENDIF.
    ENDTRY.
  ENDLOOP.

  "6. Report partial failures after all other SOs were processed
  IF lv_err_count > 0.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail = |{ lv_err_count } SO(s) not re-confirmed. First: { lv_err_text }|.
  ENDIF.

ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>SAVE_GROUP_ATP
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_ROWS                        TYPE        TT_ROWS
* | [--->] IT_SCHEDULE                    TYPE        TT_ATP_SCHEDULE
* | [--->] IV_ERROR                       TYPE        STRING(optional)
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD save_group_atp.
    DATA lt_results TYPE STANDARD TABLE OF zdpso_atp_res WITH EMPTY KEY.
    DATA lt_lines TYPE STANDARD TABLE OF zdpso_atp_line WITH EMPTY KEY.
    LOOP AT it_rows INTO DATA(ls_row).
      SELECT SINGLE data_version FROM zdpso_draft INTO @DATA(lv_version)
        WHERE batch_id = @ls_row-batch_id AND row_number = @ls_row-row_number.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Missing item draft'.
      ENDIF.
      DATA(ls_res) = VALUE zdpso_atp_res(
        mandt = sy-mandt batch_id = ls_row-batch_id row_number = ls_row-row_number
        result_kind = 'T' data_version = lv_version req_date = ls_row-requested_date
        req_qty = ls_row-quantity unit = ls_row-unit ).
      DATA lv_last TYPE dats.
      DATA lv_line TYPE i.
      DATA lv_total TYPE decfloat34.
      CLEAR: lv_last, lv_line, lv_total.
      IF iv_error IS INITIAL.
        LOOP AT it_schedule INTO DATA(ls_schedule) WHERE itm_number = ls_row-item_number.
          IF ls_schedule-confir_qty < 0 OR
            ( ls_schedule-confir_qty > 0 AND ls_schedule-req_date IS INITIAL ).
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid ATP schedule returned by SAP'.
          ENDIF.
          IF ls_schedule-confir_qty = 0. CONTINUE. ENDIF.
          lv_line = lv_line + 1.
          IF lv_line > 9999.
            RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Too many ATP schedule lines'.
          ENDIF.
          lv_total = lv_total + ls_schedule-confir_qty.
          IF ls_schedule-req_date > lv_last. lv_last = ls_schedule-req_date. ENDIF.
          APPEND VALUE #( mandt = sy-mandt batch_id = ls_row-batch_id
            row_number = ls_row-row_number result_kind = 'T' line_no = lv_line
            sched_date = ls_schedule-req_date conf_qty = ls_schedule-confir_qty
            unit = ls_row-unit sap_sched_no = ls_schedule-sched_line
            req_qty = ls_schedule-req_qty data_version = lv_version ) TO lt_lines.
        ENDLOOP.
        IF lv_total > ls_row-quantity.
          RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'ATP confirms more than the item request'.
        ENDIF.
        ls_res-conf_qty = lv_total.
        ls_res-unconf_qty = ls_row-quantity - lv_total.
        IF lv_total = ls_row-quantity AND lv_total > 0.
          ls_res-atp_date = lv_last.
          IF lv_last = ls_row-requested_date.
            ls_res-atp_status = 'O'.
            ls_res-message = 'Full quantity confirmed exactly on requested date'.
          ELSEIF lv_last > ls_row-requested_date.
            ls_res-atp_status = 'L'.
            ls_res-message = 'Full quantity confirmed later than requested date'.
          ELSE.
            ls_res-atp_status = 'B'.
            ls_res-message = 'Full quantity confirmed before requested date; review dates'.
          ENDIF.
        ELSEIF lv_total > 0.
          ls_res-atp_status = 'P'.
          ls_res-message = 'Partially confirmed; full-delivery date not known'.
        ELSE.
          ls_res-atp_status = 'N'.
          ls_res-message = 'ATP confirms zero; no delivery date available'.
        ENDIF.
      ELSE.
        ls_res-atp_status = 'E'.
        ls_res-unconf_qty = ls_row-quantity.
        ls_res-message = iv_error.
      ENDIF.
      GET TIME STAMP FIELD ls_res-checked_at.
      APPEND ls_res TO lt_results.
    ENDLOOP.
    LOOP AT it_rows INTO ls_row.
      DELETE FROM zdpso_atp_line WHERE batch_id = @ls_row-batch_id
        AND row_number = @ls_row-row_number AND result_kind = 'T'.
      DELETE FROM zdpso_atp_res WHERE batch_id = @ls_row-batch_id
        AND row_number = @ls_row-row_number AND result_kind = 'T'.
    ENDLOOP.
    INSERT zdpso_atp_res FROM TABLE @lt_results.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save complete ATP results'.
    ENDIF.
    IF lt_lines IS NOT INITIAL.
      INSERT zdpso_atp_line FROM TABLE @lt_lines.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Cannot save ATP schedule lines'.
      ENDIF.
    ENDIF.
    COMMIT WORK AND WAIT.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'ATP save outcome not confirmed; refresh'.
    ENDIF.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>SIMULATE_GROUP
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_ROWS                        TYPE        TT_ROWS
* | [--->] IT_SCHEDULES                   TYPE        TT_SCHED
* | [<-()] RT_SCHEDULE                    TYPE        TT_ATP_SCHEDULE
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD simulate_group.
    READ TABLE it_rows INDEX 1 INTO DATA(ls_first).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'No order items to simulate'.
    ENDIF.
    DATA ls_header TYPE bapisdhead.
    DATA ls_return TYPE bapireturn.
    DATA lt_items TYPE STANDARD TABLE OF bapiitemin WITH EMPTY KEY.
    DATA lt_partners TYPE STANDARD TABLE OF bapipartnr WITH EMPTY KEY.
    DATA lt_messages TYPE STANDARD TABLE OF bapiret2 WITH EMPTY KEY.
    DATA lt_schedule_in TYPE STANDARD TABLE OF bapischdl WITH EMPTY KEY.
    ls_header = VALUE #( doc_type = c_auart sales_org = c_vkorg
      distr_chan = c_vtweg division = c_spart
      req_date_h = ls_first-requested_date purch_no = ls_first-external_order_id ).
    APPEND VALUE #( partn_role = 'AG' partn_numb = ls_first-customer ) TO lt_partners.
    LOOP AT it_rows INTO DATA(ls_row).
      DATA lv_scaled TYPE p LENGTH 8 DECIMALS 0.
      lv_scaled = ls_row-quantity * 1000.
      IF lv_scaled <= 0 OR lv_scaled > 9999999999999.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Quantity outside the BAPI simulation range'.
      ENDIF.
      IF ls_row-requested_date < ls_header-req_date_h.
        ls_header-req_date_h = ls_row-requested_date.
      ENDIF.
      APPEND VALUE #( itm_number = ls_row-item_number material = ls_row-material
        plant = ls_row-plant req_qty = lv_scaled sales_unit = ls_row-unit
        req_date = ls_row-requested_date part_dlv = ls_row-part_dlv ) TO lt_items.
      "Keep the legacy simulation input contract: schedules only if uploaded.
      "For Upload-only files, quantity/date are supplied in LT_ITEMS.
      LOOP AT it_schedules INTO DATA(ls_manual) WHERE row_number = ls_row-row_number.
        APPEND VALUE #( itm_number = ls_row-item_number sched_line = ls_manual-sched_line
          req_date = ls_manual-req_date req_qty = ls_manual-req_qty ) TO lt_schedule_in.
      ENDLOOP.
    ENDLOOP.
    CALL FUNCTION 'BAPI_SALESORDER_SIMULATE'
      EXPORTING order_header_in = ls_header
      IMPORTING return = ls_return
      TABLES order_items_in = lt_items order_partners = lt_partners
        order_schedule_in = lt_schedule_in order_schedule_ex = rt_schedule
        messagetable = lt_messages.
    IF ls_return-type CA 'EAX'.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = CONV string( ls_return-message ).
    ENDIF.
    LOOP AT lt_messages INTO DATA(ls_msg) WHERE type = 'E' OR type = 'A' OR type = 'X'.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = CONV string( ls_msg-message ).
    ENDLOOP.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>VALIDATE_GROUPS
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_SCHEDULES                   TYPE        TT_SCHED(optional)
* | [<-->] CT_ROWS                        TYPE        TT_ROWS
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD validate_groups.
    DATA lt_ids TYPE SORTED TABLE OF zdpso_row-external_order_id
      WITH UNIQUE KEY table_line.
    LOOP AT ct_rows INTO DATA(ls_collect).
      IF ls_collect-external_order_id IS NOT INITIAL.
        INSERT ls_collect-external_order_id INTO TABLE lt_ids.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_ids INTO DATA(lv_id).
      DATA lt_group TYPE tt_rows.
      CLEAR lt_group.
      LOOP AT ct_rows INTO DATA(ls_member) WHERE external_order_id = lv_id.
        APPEND ls_member TO lt_group.
      ENDLOOP.
      SORT lt_group BY row_number.
      READ TABLE lt_group INDEX 1 INTO DATA(ls_first).
      DATA lv_index TYPE i.
      DATA lv_error TYPE string.
      DATA lv_invalid TYPE abap_bool.
      DATA lv_protected TYPE abap_bool.
      CLEAR: lv_index, lv_error, lv_invalid, lv_protected.
      LOOP AT lt_group INTO ls_member.
        IF ls_member-status = 'C' OR ls_member-status = 'P'.
          lv_protected = abap_true.
        ENDIF.
        IF ls_member-status = 'V'. lv_invalid = abap_true. ENDIF.
        IF ls_member-customer <> ls_first-customer.
          lv_error = 'All items of an ExternalOrderId must have the same Customer'.
        ENDIF.
      ENDLOOP.
      IF lv_protected = abap_true.
        "A draft may not be appended to an already-created order in this batch.
        LOOP AT ct_rows ASSIGNING FIELD-SYMBOL(<protected_member>)
          WHERE external_order_id = lv_id.
          IF <protected_member>-status <> 'C' AND <protected_member>-status <> 'P'.
            <protected_member>-status = 'V'.
            CLEAR <protected_member>-sales_order.
            <protected_member>-message = 'Cannot add a draft item to a created or reserved order; use a new source order'.
          ENDIF.
        ENDLOOP.
        CONTINUE.
      ENDIF.
      LOOP AT ct_rows ASSIGNING FIELD-SYMBOL(<numbered>)
        WHERE external_order_id = lv_id.
        lv_index = lv_index + 10.
        <numbered>-item_number = lv_index.
      ENDLOOP.
      SELECT SINGLE * FROM zdpso_ref INTO @DATA(ls_reference)
        WHERE sales_org = @c_vkorg AND distr_channel = @c_vtweg
          AND division = @c_spart AND external_id = @lv_id.
      IF sy-subrc = 0.
        IF ls_reference-sales_order IS INITIAL.
          LOOP AT ct_rows ASSIGNING FIELD-SYMBOL(<reserved>)
            WHERE external_order_id = lv_id.
            <reserved>-status = 'P'.
            CLEAR <reserved>-sales_order.
            <reserved>-message = 'Source order is reserved or uncertain; inspect the original batch and SM13'.
          ENDLOOP.
          CONTINUE.
        ENDIF.
        SELECT * FROM zdpso_row INTO TABLE @DATA(lt_original)
          WHERE batch_id = @ls_reference-batch_id
            AND external_order_id = @lv_id
            AND sales_order = @ls_reference-sales_order
          ORDER BY row_number.
        SELECT * FROM zdpso_sched INTO TABLE @DATA(lt_original_schedules)
          WHERE batch_id = @ls_reference-batch_id.
        DATA(lv_new) = order_fingerprint(
          it_rows = lt_group it_schedules = it_schedules ).
        DATA(lv_old) = order_fingerprint(
          it_rows = lt_original it_schedules = lt_original_schedules ).
        IF lv_invalid = abap_true OR lt_original IS INITIAL OR lv_new <> lv_old.
          lv_error = 'ExternalOrderId already belongs to a different complete order; check all items and schedules'.
        ELSEIF lv_error IS INITIAL.
          DATA lv_original_index TYPE i.
          CLEAR lv_original_index.
          LOOP AT ct_rows ASSIGNING FIELD-SYMBOL(<replayed>)
            WHERE external_order_id = lv_id.
            lv_original_index = lv_original_index + 1.
            READ TABLE lt_original INDEX lv_original_index INTO DATA(ls_original).
            <replayed>-status = 'S'.
            <replayed>-sales_order = ls_reference-sales_order.
            <replayed>-item_number = ls_original-item_number.
            IF <replayed>-item_number IS INITIAL.
              <replayed>-item_number = '000010'. "Legacy one-item SO.
            ENDIF.
            <replayed>-message = 'Already created with the same complete order; no new SO will be created'.
          ENDLOOP.
        ENDIF.
      ENDIF.
      IF lv_error IS NOT INITIAL.
        LOOP AT ct_rows ASSIGNING FIELD-SYMBOL(<invalid>)
          WHERE external_order_id = lv_id.
          <invalid>-status = 'V'.
          CLEAR <invalid>-sales_order.
          <invalid>-message = lv_error.
        ENDLOOP.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>VALIDATE_MATERIAL_UNIT
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_MATERIAL                    TYPE        MATNR
* | [--->] IV_BASE_UNIT                   TYPE        MEINS
* | [<-->] CV_UNIT                        TYPE        MEINS
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD validate_material_unit.
    IF iv_base_unit IS INITIAL.
      RAISE EXCEPTION TYPE zcx_dp_so_app
        EXPORTING iv_detail = |Material { iv_material }: base unit is missing; check MM03 Basic Data 1|.
    ENDIF.
    IF cv_unit IS INITIAL.
      cv_unit = iv_base_unit.
    ENDIF.
    IF cv_unit = iv_base_unit.
      RETURN.
    ENDIF.

    "A global T006 unit alone is insufficient. Require this material's ratio.
    SELECT SINGLE umrez, umren FROM marm
      INTO @DATA(ls_ratio)
      WHERE matnr = @iv_material AND meinh = @cv_unit.
    IF sy-subrc = 0 AND ls_ratio-umrez > 0 AND ls_ratio-umren > 0.
      RETURN.
    ENDIF.

    DATA lv_bad_unit TYPE c LENGTH 3.
    CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
      EXPORTING input = cv_unit language = 'E'
      IMPORTING output = lv_bad_unit
      EXCEPTIONS unit_not_found = 1 OTHERS = 2.
    IF sy-subrc <> 0 OR lv_bad_unit IS INITIAL.
      lv_bad_unit = cv_unit.
    ENDIF.
    DATA lv_base_text TYPE c LENGTH 3.
    CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
      EXPORTING input = iv_base_unit language = 'E'
      IMPORTING output = lv_base_text
      EXCEPTIONS unit_not_found = 1 OTHERS = 2.
    IF sy-subrc <> 0 OR lv_base_text IS INITIAL.
      lv_base_text = iv_base_unit.
    ENDIF.
    DATA(lv_allowed) = CONV string( lv_base_text ).
    SELECT meinh FROM marm INTO TABLE @DATA(lt_alternatives)
      WHERE matnr = @iv_material AND meinh <> @iv_base_unit
        AND umrez > 0 AND umren > 0
      ORDER BY meinh.
    LOOP AT lt_alternatives INTO DATA(ls_alternative).
      DATA lv_alternative_text TYPE c LENGTH 3.
      CLEAR lv_alternative_text.
      CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
        EXPORTING input = ls_alternative-meinh language = 'E'
        IMPORTING output = lv_alternative_text
        EXCEPTIONS unit_not_found = 1 OTHERS = 2.
      IF sy-subrc <> 0 OR lv_alternative_text IS INITIAL.
        CONTINUE.
      ENDIF.
      "Keep the row error short enough for the existing message field.
      IF strlen( lv_allowed ) > 75.
        lv_allowed = lv_allowed && ', ...'.
        EXIT.
      ENDIF.
      lv_allowed = lv_allowed && ', ' && lv_alternative_text.
    ENDLOOP.
    RAISE EXCEPTION TYPE zcx_dp_so_app
      EXPORTING iv_detail =
        |Material { iv_material }: Unit { lv_bad_unit } is not configured with a valid conversion. Allowed EN: { lv_allowed }. Check MM03 Units of Measure|.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Private Method ZCL_DP_SO_APP=>VERIFY_MEMBERS
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_ROWS                        TYPE        TT_ROWS
* | [--->] IT_MEMBERS                     TYPE        TT_MEMBER_VERSIONS
* | [--->] IV_EXPECTED_VERSION            TYPE        I
* | [!CX!] ZCX_DP_SO_APP
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD verify_members.
    "A row version alone cannot authorize unchanged siblings of an order.
    IF it_members IS INITIAL.
      IF lines( it_rows ) <> 1.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail =
          'Multi-item order requires the updated GUI and the complete member/version list'.
      ENDIF.
      READ TABLE it_rows INDEX 1 INTO DATA(ls_single).
      SELECT SINGLE data_version FROM zdpso_draft INTO @DATA(lv_single_version)
        WHERE batch_id = @ls_single-batch_id AND row_number = @ls_single-row_number.
      IF sy-subrc <> 0 OR iv_expected_version <= 0
        OR lv_single_version <> iv_expected_version.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Draft changed; refresh and review before processing'.
      ENDIF.
      RETURN.
    ENDIF.
    IF lines( it_members ) <> lines( it_rows ).
      RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Order membership changed; refresh and review all items'.
    ENDIF.
    DATA lt_seen TYPE SORTED TABLE OF zdpso_row-row_number WITH UNIQUE KEY table_line.
    LOOP AT it_members INTO DATA(ls_version).
      FIND REGEX '^[0-9]{1,6}$' IN ls_version-row_number.
      IF sy-subrc <> 0 OR ls_version-row_number = '0'.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Invalid order member'.
      ENDIF.
      DATA(lv_row) = CONV zdpso_row-row_number( ls_version-row_number ).
      INSERT lv_row INTO TABLE lt_seen.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Duplicate order member'.
      ENDIF.
      READ TABLE it_rows INTO DATA(ls_member) WITH KEY row_number = lv_row.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'Order member changed; refresh'.
      ENDIF.
      SELECT SINGLE data_version FROM zdpso_draft INTO @DATA(lv_version)
        WHERE batch_id = @ls_member-batch_id AND row_number = @lv_row.
      IF sy-subrc <> 0 OR ls_version-data_version <= 0
        OR ls_version-data_version <> lv_version.
        RAISE EXCEPTION TYPE zcx_dp_so_app EXPORTING iv_detail = 'An order item changed; refresh and review the complete order'.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.