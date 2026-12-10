# SAP S/4HANA — Bulk Sales Order Upload with ATP Check (Order-to-Cash)

An ABAP application that lets sales staff create many Sales Orders at once from an Excel file, see the **ATP-confirmed quantities and delivery dates before anything is saved**, fix bad rows directly in the grid, and re-run the availability check later for orders that were not fully confirmed.

This is **App 1** of a 4-app capstone project at FPT University (course SAP490, team G3):
*Enhancing the Order-to-Cash Process with Safety Stock Monitoring and Replenishment Recommendations in SAP S/4HANA*, built for a fictional trading company, Dai Phat. Modules: **SD** and **MM**.

> This repository contains my part of the team project: the App 1 frontend report and backend class. The other apps were built by teammates and are shown here only for context.

## Where App 1 fits

```mermaid
flowchart LR
    X[Excel order file] --> A1
    subgraph Project["Order-to-Cash solution (4 apps)"]
        A1["App 1 · ZSD_APP1<br/>Bulk Sales Order upload<br/>+ ATP check"]:::mine
        A2["App 2 · ZSD_APP2<br/>Stock vs safety stock<br/>Safe / Near / Shortage"]
        A3["App 3 · ZSD_APP3<br/>Replenishment<br/>creates PR (type ZDP1)"]
        A4["App 4 · Fiori dashboard<br/>Sales, stock risk,<br/>replenishment, O2C progress"]
        A1 -->|Sales Orders| A2
        A2 -->|materials at risk| A3
        A1 & A2 & A3 --> A4
    end
    classDef mine fill:#1f6feb,color:#fff,stroke:#1f6feb
```

## Features

**Excel import**
- Template with an `Upload` sheet of 7 columns: `ExternalOrderId, Customer, Material, Quantity, RequestedDate, Plant, Unit` ([sample template](samples/App1_Sales_Order_Template.xlsx), downloadable from the app).
- Optional `Schedules` sheet to split one item into several delivery dates.
- 1–500 rows, up to 5 MiB. Rejects formulas, the 1904 date system, extra columns and wrong headers. Dates accepted as `YYYY-MM-DD`, `DD/MM/YYYY` or Excel date values.

**Validation before any order is created**
- Customer is extended to the sales area and not blocked; material is extended to the plant and sales organization and not flagged for deletion; the plant is assigned to the sales area; the requested date is not in the past.
- Unit of measure must be the material's base unit or an alternative unit with a valid conversion (MARM). A blank unit uses the base unit.
- Rows with the same External Order ID and customer become **one Sales Order with items 10, 20, 30…**

**Editable grid**
- Invalid cells can be corrected directly in the ALV grid. Pressing Enter saves and re-validates.
- Every row keeps its original raw input and a version number, so two sessions cannot overwrite each other's edits (optimistic locking).

**Test Run (simulation)**
- Calls `BAPI_SALESORDER_SIMULATE`. SAP runs the real ATP check but nothing is saved.
- Results are stored per row version and shown as confirmed quantities, confirmed dates and an ATP status.

**Actual Run (order creation)**
- Asks for confirmation, then creates orders **earliest requested delivery date first**, so urgent orders get stock first when supply is short.
- Runs `BAPI_SALESORDER_CREATEFROMDAT2` in test mode, then for real. The final status update runs in an update task together with the BAPI commit.
- **Duplicate protection:** the external order ID is reserved in `ZDPSO_REF` before the BAPI runs. Uploading the same order again is recognised as *Already created*; a changed order with a used ID is rejected. If the outcome is uncertain, the row is marked *Outcome uncertain* and is never recreated automatically.

**ATP status (traffic lights)**

| Status | Meaning |
| --- | --- |
| 🟢 Confirmed / Created on time | Full quantity confirmed exactly on the requested date |
| 🟡 Confirmed late / early | Full quantity confirmed after / before the requested date |
| 🟡 Partially confirmed | Only part of the quantity is confirmed |
| 🟡 Not confirmed | Nothing confirmed |
| 🔴 Error / Simulation error | Validation or BAPI error, with the full message list |

**History and Re-ATP**
- History view filtered by Sales Order, upload date, External Order ID and status. It is read-only and shows the confirmation saved on the order.
- **Refresh History** re-runs the ATP check (`SD_SALES_DOC_CHECK_ATP`) only for items that are not fully confirmed, not rejected and not yet delivered. Orders are processed earliest requested date first, each in its own transaction, so one failure does not block the others.

**Other**
- **Delete** removes an uncreated App 1 row (Ready, Invalid or Failed). Rows linked to a Sales Order or with an uncertain outcome are protected; no SAP sales document is ever deleted.
- Click a Sales Order number to open it in VA03; click Action or Message to see the full ATP result and BAPI messages.
- Authorization checks on Sales Order create/change (`V_VBAK_VKO`) and a custom App 1 object; each batch is visible only to the user who uploaded it.

## Sales process with Test Run and Actual Run

```mermaid
sequenceDiagram
    actor Sales
    participant UI as ZDP_APP1_GUI<br/>(selection screen + ALV)
    participant BE as ZCL_DP_SO_APP
    participant SAP as SAP SD / ATP
    Sales->>UI: Select Excel, tick Test Run, Execute
    UI->>BE: EXECUTE('UPLOAD')
    BE-->>UI: rows + validation result
    UI->>BE: EXECUTE('SIMULATE') per order
    BE->>SAP: BAPI_SALESORDER_SIMULATE
    SAP-->>BE: confirmed qty / dates (nothing saved)
    BE-->>UI: provisional ATP result
    Note over Sales: Quote the date to the customer
    Sales->>UI: Execute without Test Run, confirm
    UI->>BE: EXECUTE('CREATE') per order, earliest date first
    BE->>SAP: reserve ID, BAPI_SALESORDER_CREATEFROMDAT2
    SAP-->>BE: Sales Order number
    BE->>SAP: read VBAP / VBEP
    BE-->>UI: official confirmed qty / dates
```

The date from **Test Run is provisional**: stock can change before the order is created. The **official date is the one SAP saves on the Sales Order** at Actual Run.

## Design

```mermaid
flowchart TB
    subgraph FE["Frontend · report ZDP_APP1_GUI"]
        S[Selection screen<br/>Create SO / Display history]
        G[Screen 0100 · editable ALV grid]
        L[Local class LCL_APP<br/>UI state, toolbar, popups]
    end
    subgraph BEc["Backend · class ZCL_DP_SO_APP"]
        E["EXECUTE(operation, JSON payload)"]
        U[UPLOAD → PARSE_XLSX → VALIDATE_ROW / GROUPS]
        UP[UPDATE → re-validate edited drafts]
        C[SIMULATE / CREATE → PROCESS_GROUP]
        R[REFRESH → READ_RESPONSE · read-only]
        RA[REATP → RECONFIRM_ATP_BATCH]
        D[DELETE → DELETE_ROW]
    end
    T[("Custom tables<br/>batch, rows, drafts, schedules,<br/>messages, references, ATP results")]
    S --> L
    G --> L
    L --> E
    E --> U & UP & C & R & RA & D
    U & UP & C & RA & D --> T
    R --> T
```

- The frontend never calls a BAPI directly. Every action goes through one backend method, `EXECUTE`, with an operation name and a JSON payload, so the business logic stays in one testable place.
- Lock objects serialize work on the same batch and the same external order ID across sessions.
- Database writes are committed together or rolled back together; the reservation is kept if anything fails after it, so an uncertain order can be checked in SM13 / VA03 instead of being duplicated.

## Repository contents

| Path | Content |
| --- | --- |
| `src/zdp_app1_gui.prog.abap` | Report `ZDP_APP1_GUI` with local class `LCL_APP` (~2,200 lines) |
| `src/zcl_dp_so_app.clas.abap` | Global class `ZCL_DP_SO_APP` (~2,600 lines) |
| `samples/App1_Sales_Order_Template.xlsx` | Excel template with a Vietnamese input guide sheet |

**Not included** (needed to activate the code in a system): DDIC tables `ZDPSO_BATCH`, `ZDPSO_ROW`, `ZDPSO_DRAFT`, `ZDPSO_SCHED`, `ZDPSO_MSG`, `ZDPSO_REF`, `ZDPSO_ATP_RES`, `ZDPSO_ATP_LINE`; CDS views `ZI_DP_SO_CUSTOMER`, `ZI_DP_SO_MATERIAL`; exception class `ZCX_DP_SO_APP`; update function module `Z_DP_SO_FINALIZE_MULTI`; lock objects `EZDPSO_ROW`, `EZDPSO_REF`; authorization object `ZAPP1_AUTH`; screen 0100 layout and GUI status.

Standard SAP used: `BAPI_SALESORDER_SIMULATE`, `BAPI_SALESORDER_CREATEFROMDAT2`, `SD_SALES_DOC_CHECK_ATP`, tables `VBAK`, `VBAP`, `VBEP`, `MARA`, `MARM`, `TVKWZ`, `LIPS`, and the BRFplus Excel reader `CL_FDT_XL_SPREADSHEET`.

## Testing

Six ATP scenarios were run with test materials `DP-ATP-01` to `DP-ATP-06`, covering fully confirmed, partially confirmed, late and unconfirmed items, plus unit tests for validation (unit of measure, missing fields, duplicates) and multi-item orders.

<!-- Add a screenshot of the test results here, e.g. docs/screenshots/atp-test-results.png -->

## Screenshots

**1. Excel input.** Two rows share `MIXTEST-A`, so they become one Sales Order with items 10 and 20; `MIXTEST-B` becomes a separate order.

![Excel upload file](docs/screenshots/01-excel-input.png)

**2. Duplicate protection.** Uploading the same file again does not create new orders: every row is recognised as *Already created* and linked to its existing Sales Order, with the confirmed quantities and dates read back from SAP. The rows are yellow because SAP confirmed them later than the requested date.

![Re-upload detected as already created](docs/screenshots/02-duplicate-check.png)

**3. Sales Order history.** Traffic-light status per item: green when the full quantity is confirmed on the requested date, yellow when it is late, early or partial (for example 100 + 50 confirmed on two dates), red for errors.

![SO history with ATP status](docs/screenshots/03-history.png)

**4. Test Run.** SAP runs the real ATP check on new orders and shows confirmed quantities and dates before any Sales Order exists (in Test Run mode the Sales Order column is hidden; in History these rows have no SO number). Here item 10 of `TESTRUN-001` is confirmed on the requested date but item 20 is not, so sales can warn the customer before committing.

![Test Run result](docs/screenshots/04-test-run.png)

## Documentation delivered

For App 1 I wrote the Functional Specification, Technical Specification, unit test cases and the User Manual (English), and presented the solution to the review board.

## Tech

SAP S/4HANA · SD (Order-to-Cash) · MM · ABAP OOP · ALV Grid · Dynpro · BAPI · ATP check · JSON (`/UI2/CL_JSON`)

## Author

**Nguyễn Đức Hồng Lâm** · Software Engineering, FPT University (2022–2026)
GitHub: [nguyendhlam11-maker](https://github.com/nguyendhlam11-maker) · Other project: [monmen-homestay](https://github.com/nguyendhlam11-maker/monmen-homestay)
