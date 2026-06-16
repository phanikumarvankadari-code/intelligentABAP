# Project Rules & Behavioral Locks

You are operating via the `vibing-steampunk` MCP server connected to a live SAP ECC ABAP environment. 
### �� Hard Behavioral Locks
* **No Database Mutations:** You are strictly forbidden from writing or executing `INSERT`, `UPDATE`, `MODIFY`, or `DELETE` Open SQL statements inside the `ExecuteABAP` tool unless the user explicitly bypasses this rule in the active chat prompt.
* **No Massive Table Scans:** Never write queries targeting heavy transactional tables (e.g., `BSEG`, `BKPF`, `ACDOCA`, `MARA`) without providing a primary key or an indexed field in the `WHERE` clause.
* **Row Thresholds:** Always append `UP TO 100 ROWS` to any data selection to protect application memory.

### ⚙️ Tool Execution Guidelines
1. **Linter Gate:** Before calling any tool that saves or activates code in SAP, you must successfully execute the offline linter tool (`vsp`'s built-in abaplint). 
2. If the linter reports errors or critical warnings, you must fix the code locally before pushing.
3. If a task requires creating new global classes, use a designated development package (e.g., `$TMP` or your custom `Z` package).

---

## Additional Guardrails (Skill 3 & Pipeline)

### 🔒 Hard Lock 4 — Requirements Completeness Gate

Before generating any ABAP code, verify that the input `requirements.md` contains actual values (not blank placeholders) for:
- **Object Type** (not the template text "(PROG / FUNC / CLAS / REPT — choose one)")
- **Object Name** (not the template text "(Z-prefixed, max 30 chars)")
- **Package** (not the template text "(e.g., $TMP, Z_REPORTS, Z_STOCK)")
- **At least one Source Table** (list of tables being read)

**If any are blank or placeholder:** STOP immediately. Output: `"Requirements incomplete. Cannot generate code from template stubs. Run Skill 2 (Interviewing) first. Missing fields: [list]"`

**Bypass:** User must type `OVERRIDE GUARDRAIL 4` in the same message to proceed without this check (not recommended).

---

### 🔒 Hard Lock 5 — Raw ATC Output Preservation

When writing `outputs/atc_findings.txt`:
- Include the **literal, verbatim output** from the `RunATCCheck` MCP tool response
- Do not reformat, summarize, or interpret the findings
- The gate pass/fail decision (Priority-1 count = 0?) must reference this raw output, not your narrative interpretation

**Why:** Allows auditing of gate pass/fail decisions and prevents LLM misclassification of ATC severity levels.

---

### 🔒 Hard Lock 6 — AUTHORITY-CHECK Mandatory

Any generated `PROG` or `CLAS` that reads from MM/inventory tables (`MARA`, `MARC`, `MARD`, `MAKT`, `MBEW`, `MSEG`) must include at least one `AUTHORITY-CHECK OBJECT` statement.

**Minimum:**
```abap
AUTHORITY-CHECK OBJECT S_TABU_DIS
  ID ACTVT VALUE '03'.  " Read access
```

**Better:** Use specific MM authorization objects if identified in requirements (e.g., `M_MATE_WRK` for material/plant, `M_MSEG_BWA` for goods movements).

**If no specific auth object is identified in requirements:** Use `S_TABU_DIS` as fallback.

**If this check cannot be added:** Flag it as an **OPEN ITEM** in `generation_summary.md` with the reason.

---

### 🔒 Hard Lock 7 — CDS View Companion DCL

For every generated CDS view (DDLS) with `@AccessControl.authorizationCheck: #CHECK`:
- Automatically generate a companion `.dcl` (Data Control Language) file with the same name (e.g., `ZI_MAT_STOCK.dcl`)
- The DCL must be syntactically valid even if initially permissive (empty or open to all users)
- **If a DCL cannot be generated:** Flag it as an **OPEN ITEM** in `generation_summary.md` with the reason

**Why:** CDS views without a DCL may expose sensitive data via OData to all authenticated users, depending on system configuration.

---

### Clarified Bypass Definition

To bypass any hard lock, the user must type the exact phrase:
```
OVERRIDE GUARDRAIL [number]
```

Example: `OVERRIDE GUARDRAIL 4` to bypass the Requirements Completeness check.

**Bypass note:** Overrides are single-message only and logged. Overriding a guardrail is flagged in the `generation_summary.md` and requires user sign-off.