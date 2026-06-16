# Skill 3 — ABAP Code Creation

## Purpose
Generate standards-compliant ABAP code from a completed requirements document. Run 3 quality gates (Syntax → ATC → Unit tests). Write files only — never deploy.

---

## Input
- **`workspace/ticket<TICKET_ID>/inputs/requirements.md`** — fully completed by Skill 2

## Output
- **`workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>.abap`** — generated ABAP source code
- **`workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json`** — object metadata for Skill 4 deployment
- **`workspace/ticket<TICKET_ID>/outputs/atc_findings.txt`** — ATC results (even if clean)
- **`workspace/ticket<TICKET_ID>/outputs/generation_summary.md`** — what was built and why

---

## Generation Process

### Step 0: Load Guardrails & Gate Requirements (CRITICAL)

1. **Read `skills/skill-3-abap-code-creation/Guardrails.md`** immediately
   - Apply Hard Locks 1-7 for the entire duration of Skill 3
   
2. **Run Requirements Completeness Gate (Hard Lock 4)**
   
   Check that `workspace/ticket<TICKET_ID>/inputs/requirements.md` has actual values for:
   - Object Type (not template text "(PROG / FUNC / CLAS / REPT — choose one)")
   - Object Name (not template text "(Z-prefixed, max 30 chars)")
   - Package (not template text "(e.g., $TMP, Z_REPORTS, Z_STOCK)")
   - At least one Source Table (not template text or blank)
   
   **If ANY are blank or placeholder text:**
   - STOP immediately
   - Output: `"❌ Requirements incomplete. Cannot generate code from template stubs. Run Skill 2 (Interviewing) first to fill in all fields. Missing: [field list]"`
   - Do NOT proceed to Step 1
   - User must rerun Skill 2, then restart Skill 3
   
   **If ALL mandatory fields have real values:**
   - Continue to Step 0.3

3. **Verify SAP Objects Exist** (before generating any code)
   
   For each table/FM/CDS view/class in the requirements, verify it exists on the target system:
   - **Tables**: Check Data Dictionary (SE11) — e.g., MARA, MARD, MAKT
   - **Function Modules**: Check Function Library (SE37)
   - **CDS Views**: Check CDS Repository
   - **Classes**: Check Class Library (SE24)
   - **Fields**: Verify each field exists within the table (e.g., MARA-MATNR, MARD-LABST)
   
   **If object does NOT exist:**
   - Stop code generation
   - Report missing object with exact name
   - Ask: "Should I use a different table/FM/class that exists?"
   - Do NOT generate code using non-existent objects
   
   **If all objects exist:**
   - Note field names, key structure, WHERE clause constraints
   - Proceed to Step 1

---

### Step 1: Parse Requirements
Read `workspace/ticket<TICKET_ID>/inputs/requirements.md` and extract:
- Object type (PROG, FUNC, CLAS, REPT)
- Object name (Z-prefixed)
- Package
- Purpose, business logic, data fields, edge cases
- **Proposed tables, FMs, CDS views, classes** (from requirements.md Block 3)

### Step 2: Generate ABAP Source Code
Write `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>.abap` following the standards from `guidelines` file: ./CodingGuidelines.md

**Mandatory coding rules:**
- **Language**: ABAP 7.50+ (inline declarations, string templates, table expressions)
- **Naming**: Z prefix + snake_case variables (lv_*, lt_*, ls_*, lr_*, gc_*)
- **No SELECT ***: Always list fields explicitly
- **No SELECT in LOOP**: Use FOR ALL ENTRIES with `IF ... IS NOT INITIAL` guard
- **ALV standard**: `cl_salv_table` only (no REUSE_ALV, no WRITE statements)
- **Database access**: Always WHERE clause with indexed keys, check `sy-subrc` after SELECT
- **Nesting**: Max 2 levels deep; refactor deeper logic into helper methods
- **OOP**: Use classes and methods; avoid global variables
- **Error handling**: TRY...CATCH for critical operations

**Example structure for a PROG:**
```abap
PROGRAM zmat_stock_report.

* Constants
CONSTANTS gc_max_rows TYPE i VALUE 10000.

* Types
TYPES: BEGIN OF ts_material,
         matnr TYPE mara-matnr,
         maktg TYPE makt-maktg,
         labst TYPE mard-labst,
       END OF ts_material.

* Selection Screen (if needed)
SELECTION-SCREEN BEGIN OF BLOCK blk_inputs.
  PARAMETERS: p_plant TYPE marc-werks OBLIGATORY,
              p_from TYPE datum,
              p_to TYPE datum.
SELECTION-SCREEN END OF BLOCK blk_inputs.

* START-OF-SELECTION
START-OF-SELECTION.
  DATA(lv_msg) = 'Fetching material stock data...'.
  MESSAGE lv_msg TYPE 'I'.
  
  SELECT matnr, maktg, labst
    INTO TABLE @DATA(lt_materials)
    FROM mara
    INNER JOIN mard ON mara~matnr = mard~matnr
    INNER JOIN makt ON mara~matnr = makt~matnr
    WHERE mard~werks = @p_plant
      AND mard~lvorm = ' '
    UP TO @gc_max_rows ROWS.
  
  IF sy-subrc <> 0.
    MESSAGE 'No materials found' TYPE 'E'.
    RETURN.
  ENDIF.
  
  PERFORM display_alv USING lt_materials.

* ALV Display
FORM display_alv USING pt_data TYPE TABLE OF ts_material.
  TRY.
    DATA(lo_alv) = cl_salv_table=>factory(
      EXPORTING
        list_display = abap_false
      IMPORTING
        r_salv_table = lo_alv
      CHANGING
        t_table = pt_data ).
    lo_alv->display( ).
  CATCH cx_salv_msg INTO DATA(lo_ex).
    MESSAGE lo_ex->get_text( ) TYPE 'E'.
  ENDTRY.
ENDFORM.
```

### Step 3: Create Metadata File
Write `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>_meta.json`:
```json
{
  "objectName": "ZMAT_STOCK_REPORT",
  "objectType": "PROG",
  "package": "$TMP",
  "description": "Fetch and display material stock levels",
  "sourceFile": "workspace/ticket<TICKET_ID>/inputs/ZMAT_STOCK_REPORT.abap",
  "transportable": false,
  "transportRequest": "TBD",
  "ticketId": "<TICKET_ID>",
  "createdAt": "2026-05-27T14:30:00Z",
  "generatedBy": "IntelligentABAP Skill 3",
  "deploymentNotes": "Copy package and TR info from requirements.md Block 1, Q3/Q6-Q7"
}
```

---

## Quality Gates (Run in Order — All Must Pass)

### Gate 1: Syntax Check
Use SAP MCP tool: `SyntaxCheck`

**Input**: `inputs/<OBJECT_NAME>.abap`
**Pass criteria**: 0 syntax errors
**Fail action**: Report error, stop. Do not proceed to Gate 2.

### Gate 2: ATC (ABAP Test Cockpit)
Use SAP MCP tool: `RunATCCheck`

**Input**: `inputs/<OBJECT_NAME>.abap`
**Pass criteria**: 0 Priority-1 findings (Priority-2+ are warnings, acceptable)
**Fail action**: Report findings to `outputs/atc_findings.txt`, stop. Do not proceed to Gate 3.
**If pass**: Write results to `outputs/atc_findings.txt` anyway (for audit trail)

### Gate 3: Unit Tests
Use SAP MCP tool: `RunUnitTests` (CLAS objects only)

**Input**: `inputs/<OBJECT_NAME>.abap`
**Pass criteria**: All unit tests green
**Note**: For PROG, FUNC, REPT: this gate is skipped (no unit tests required for these types)
**If CLAS and fails**: Stop. Report error.
**If CLAS and passes**: Continue.

---

## Quality Gate Output

Write `workspace/ticket<TICKET_ID>/outputs/atc_findings.txt` with:
```
═══════════════════════════════════════════
  ATC REPORT — ZMAT_STOCK_REPORT
═══════════════════════════════════════════
Date/Time: 2026-05-27 14:35:00
Object    : ZMAT_STOCK_REPORT (PROG)
Status    : ✅ CLEAN

Priority-1 findings: 0
Priority-2 findings: 0
Priority-3 findings: 0

All quality gates passed. Ready for deployment.
```

---

## Generation Summary

Write `workspace/ticket<TICKET_ID>/outputs/generation_summary.md`:
```markdown
# Generation Summary

## Object Created
- **Name**: ZMAT_STOCK_REPORT
- **Type**: PROG
- **Package**: $TMP
- **Source**: inputs/ZMAT_STOCK_REPORT.abap

## What Was Built
- Material stock report that fetches and displays stock levels by plant
- Uses cl_salv_table for ALV display
- Supports selection screen filters (plant, date range)
- Handles missing materials gracefully

## Standards Applied
- ABAP 7.50+ syntax with inline declarations
- All database fields explicitly listed (no SELECT *)
- Single WHERE clause with indexed key (WERKS)
- cl_salv_table for ALV (no legacy REUSE_ALV)
- Comprehensive error handling (TRY...CATCH + sy-subrc checks)

## Quality Gates
- ✅ Gate 1 (Syntax): 0 errors
- ✅ Gate 2 (ATC): 0 Priority-1 findings
- ✅ Gate 3 (Unit tests): N/A (PROG type)

## Metadata
- File: workspace/ticket<TICKET_ID>/inputs/ZMAT_STOCK_REPORT_meta.json
- Ready for Skill 4 deployment

---

Generated by IntelligentABAP Skill 3 on 2026-05-27
```

---

## Task 2 Support (Update Existing Object)

If the object already exists (Task 2), **auto-detect** via:
1. Check if `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>.abap` exists locally
2. If yes, read it and note that we're in **update mode**
3. Call SAP MCP tool: `GetSource` to fetch the current object from SAP
4. Generate the updated code based on new requirements
5. Run the same 3 quality gates
6. Overwrite `workspace/ticket<TICKET_ID>/inputs/<OBJECT_NAME>.abap` and `_meta.json`

---

## How to Invoke This Skill

```
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticket<TICKET_ID>/inputs/requirements.md
```

Replace `<TICKET_ID>` with the ticket ID.

**Example:**
```
Read skills/skill-3-abap-code-creation/SKILL.md and generate ABAP for workspace/ticketKAN-1/inputs/requirements.md
```

---

## SAP MCP Tools Used
- `SyntaxCheck` — Gate 1
- `RunATCCheck` — Gate 2
- `RunUnitTests` — Gate 3 (CLAS only)
- `GetSource` — Task 2 (update mode)
- `WriteSource` — write code to SAP (temporary, for quality checks)

---

## Important Notes

- **Verify object existence FIRST** — Step 0 is mandatory. Check all tables, FMs, CDS, classes on SAP server before writing code. Never assume objects exist.
- **Never deploy** — Skill 3 only writes files. Skill 4 handles deployment.
- **All 3 gates must pass** — don't skip any gate.
- **ATC Priority-1 is non-negotiable** — fix and re-run if needed.
- **Task 2 auto-detection** — check if object exists before generating.
- **If verification fails** — stop, report missing object, ask user for alternative. Do not generate code with non-existent objects.
