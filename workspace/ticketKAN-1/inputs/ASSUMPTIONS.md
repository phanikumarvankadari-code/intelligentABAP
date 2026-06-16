# Senior Consultant Assumptions — KAN-1 Stock Report

**Prepared by:** Senior ABAP/Functional Consultant  
**Date:** 2026-06-14  
**Ticket:** KAN-1 — Material Stock Report (CDS + Class + Program)

---

## Data Access Assumptions (Block 3)

### Q2: Required Fields
Based on standard inventory reporting practices, the following fields are **mandatory** in output:

**Material Level:**
- MATNR (Material Number) — PK
- MAKTX (Material Description) — from MAKT
- MTART (Material Type)
- MEINS (Base Unit of Measure)

**Plant/Storage Location Level:**
- WERKS (Plant) — PK
- LGORT (Storage Location) — PK
- LABST (Unrestricted Stock) — from MARD
- UMLMC (In-Transit Stock) — from MARD
- EINME (Unit of Measure for Stock) — from MARD

**Valuation (Optional):**
- VERPR (Standard Price) — from MBEW
- DRSMG (Stock Value = LABST × VERPR)

**Audit:**
- AEDAT (Last Change Date) — from MARD
- AENDU (Last Changed By) — from MARD

### Q3: Filtering Criteria
**WHERE conditions** in CDS view (pre-filtering on server, not app-layer):

```
WHERE mara~lvorm = ' '           /* Material not deleted */
  AND marc~lvorm = ' '           /* Plant data not deleted */
  AND marc~pstat = 'AX'          /* Plant-level: Archived or Active (exclude planning-only) */
  AND marc~dismm IN ('S', 'V')   /* Demand-Driven + Manual Replenishment (exclude non-stock) */
  AND mard~lgort IN s_lgort      /* Storage location range filter (user-provided) */
```

**Runtime filters** (user selects in ABAP program):
- Material number range: `s_matnr` (user input)
- Plant: `s_werks` (user input, default = current plant)
- Storage location: `s_lgort` (user input)
- Stock threshold: `p_minqty` (display only materials with LABST > threshold)

### Q4: Data Volume & Performance
**Expected Volume:**
- Materials in scope: 500–2,000 per plant
- Storage locations: 5–15 per plant
- **Total rows in report:** 2,500–30,000 (small-medium dataset)

**Performance Strategy:**
- CDS view uses **indexed fields** (MATNR, WERKS, LGORT)
- No nested loops in ABAP → ALV handles all aggregation
- **No pagination needed** — ALV can handle 30K rows comfortably

### Q5: Write Operations
**Stock Report is READ-ONLY** — NO write operations.

---

## Business Logic Assumptions (Block 2 Recap)

### Validations
- **Upstream in CDS view:** deleted material/plant filtering
- **ABAP layer:** range validation, authorization checks
- **No write-back to SAP** — report is informational only

### Calculations
- **Stock Value:** LABST × VERPR (calculated column in CDS, optional display)
- **Days of Supply:** (LABST + UMLMC) ÷ (Average Daily Consumption from AFAB/MKPF) — **OPTIONAL, Phase 2**
- **Reorder Alert:** IF LABST < 10 THEN red flag — **OPTIONAL, Phase 2**

### Multi-Step Workflow
1. User enters filters (material range, plant, storage location)
2. ABAP program validates inputs against SAP master data
3. CDS view fetches pre-filtered stock data (indexed lookup)
4. Class `ZCL_MAT_STOCK` enriches with descriptions + pricing
5. ALV displays with sort/filter/subtotal capabilities
6. User exports to Excel or posts adjustments (future phase)

### Error Handling
- All errors → popup `MESSAGE` (type E/W/I)
- Message class: `ZMC_STOCK_RPT`
- No silent failures; no write-to-log-file-only pattern

---

## Architecture Assumptions

### Object Design
| Object | Type | Responsibility |
|--------|------|-----------------|
| `ZI_MAT_STOCK` | CDS View | Data retrieval + joins + pre-filtering |
| `ZCL_MAT_STOCK` | Class | Business logic, enrichment, ALV prep |
| `ZMAT_STOCK_REPORT` | Program | UI, user interaction, exports |

### Naming & Standards
- **Z-prefix namespace:** All custom objects start with Z (customer requirement)
- **ABAP 7.50+:** Modern syntax (inline declarations, VALUE #, CORRESPONDING #)
- **OOP mandatory:** Class-based design; no FORM routines
- **ALV framework:** cl_salv_table only (no legacy REUSE_ALV)
- **CDS language:** SQL with ABAP DDL syntax

### Coding Standards
- Refer: `skills/skill-3-abap-code-creation/CodingGuidelines.md`
- **Pre-flight checks:** All tables/FMs/classes verified on SAP server via VSP before use
- **No hard-coded values:** Use constants (gc_*) or customizing tables
- **Comments explain WHY, not WHAT**

### Transport & Deployment
- **Transport Request:** PROD_KAN1 (placeholder — create actual TR in SE10)
- **Package:** ZEX_VANKAPH (customer personal development package)
- **Quality gates:** Syntax check → ATC → Unit tests (if applicable)

---

## Assumptions NOT Made (Out of Scope — Phase 2)

1. ❌ Multi-currency valuation (assume company currency only)
2. ❌ Batch/serial number detail (aggregate by material level)
3. ❌ Reorder point automation (informational report only)
4. ❌ Integration with procurement (no PO data fetch)
5. ❌ Historical trending (snapshot report, not time-series)
6. ❌ Email distribution (user exports manually)

---

## Sign-Off

**Senior Consultant Assumptions:** Approved ✅  
**Ready for:** Code generation (Skill 3)
