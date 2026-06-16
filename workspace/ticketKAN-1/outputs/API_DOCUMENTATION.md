# API Documentation — ZMAT_STOCK_REPORT

## Program Interface

### Execution

**Transaction Code**: SE38 (ABAP Editor) or SA38 (Execute Program)
**Program Name**: ZMAT_STOCK_REPORT
**Type**: Report Program with Selection Screen
**Language**: ABAP 7.50+

### Selection Screen Parameters

#### p_werks — Plant/Warehouse Filter
```
Field Name    : p_werks
Data Type     : CHAR(4)
Mandatory     : No
Domain        : WERKS (plant code domain)
Length        : 4
Range Support : Yes (single value or range Plant1 TO Plant2)
```

**Description**: Filter results by plant code (warehouse location).

**Examples**:
- Single value: `1000` (plant 1000 only)
- Range: `1000 TO 2000` (plants 1000, 1100, 1200, ... 2000)
- Blank: (no filter — all plants)

**Common values**:
- 1000 — Main Plant
- 2000 — Distribution Center
- 3000 — Regional Warehouse
- (see MARC table for your instance's plants)

---

#### p_matnr — Material Number Filter
```
Field Name    : p_matnr
Data Type     : CHAR(18)
Mandatory     : No
Domain        : MATNR (material number domain)
Length        : 18
Range Support : Yes (single value or range Mat1 TO Mat2)
```

**Description**: Filter results by material number.

**Examples**:
- Single value: `000000000000000001` (material 1)
- Range: `000000000000000001 TO 000000000000001000` (materials 1-1000)
- Blank: (no filter — all materials)

**Format**: 18-character left-padded numeric string (leading zeros)

---

## Output Format

### ALV Report Columns

The ALV grid displays the following columns (left to right):

| # | Column Header | Field | Type | Width | Format | Sortable |
|---|---------------|-------|------|-------|--------|----------|
| 1 | Material Number | MATNR | CHAR(18) | 18 | Right-aligned | Yes |
| 2 | Description | MAKTX | CHAR(40) | 40 | Left-aligned | Yes |
| 3 | Plant | WERKS | CHAR(4) | 4 | Right-aligned | Yes |
| 4 | Storage Location | LGORT | CHAR(4) | 4 | Right-aligned | Yes |
| 5 | Unrestricted Stock | LABST | DECIMAL(13,3) | 13 | Right-aligned, Decimal | Yes |
| 6 | Unit of Measure | MEINS | CHAR(3) | 3 | Left-aligned | Yes |
| 7 | Valuation Class | BKLAS | CHAR(4) | 4 | Left-aligned | Yes |

### ALV Toolbar Features
- **Sort**: Click column header to sort ascending/descending
- **Filter**: Use ALV filter icon (funnel) to filter by column values
- **Export to Excel**: Click spreadsheet icon in toolbar
  - Format: .XLSX (Microsoft Excel 2007+)
  - Includes: All columns, all visible rows
  - Ready for: Pivot tables, charts, further analysis in Excel

### Data Types & Formatting

**MATNR (Material Number)**
- Type: Character (18 chars)
- Format: Left-padded with zeros
- Example: `000000000000000123` (material 123)
- Sortable: Lexicographic (as text)

**LABST (Stock Quantity)**
- Type: Decimal (13 digits, 3 decimal places)
- Format: 9,999,999,999.999
- Example: `1234567.500` (1.2M units, 3 decimal places)
- Sortable: Numeric
- Unit: Defined by MEINS field

**WERKS, LGORT, BKLAS**
- Type: Character codes
- Format: Alphanumeric (right-padded with spaces if needed)
- Sortable: Lexicographic

---

## Return Codes & Status Messages

### Success Messages
- `Found {N} materials with stock` — Query executed, N rows returned
- (ALV displays silently if 1+ rows found)

### Warning Messages
- `No materials found matching criteria` — Query returned 0 rows
  - Action: Refine filters, re-execute

### Error Messages
- `No data to display` — Selection screen executed but no data fetched
  - Cause: Database error or filter mismatch
  - Action: Check filters, retry

- `Database error [exception text]` — Database connectivity or SQL error
  - Cause: Table access denied, connection lost, corrupt data
  - Action: Contact SAP admin, check tables via SE11

- `[ALV exception text]` — ALV display framework error
  - Cause: Memory issue, corrupted ALV state, display driver error
  - Action: Retry, contact SAP admin if persistent

---

## Integration Points

### Database Tables (READ-ONLY)
- **MARA** (Material Master) — read material descriptions, UOM, valuation class
- **MARD** (Material Warehouse Data) — read stock quantities by plant/location
- **MARC** (Plant Data) — implicit validation (material-plant existence)
- **MAKT** (Material Short Text) — optional, for UI display

### ALV Framework
- **cl_salv_table** — interactive ALV display with sorting, filtering, export
- **Export format**: .XLSX (Excel) via native ALV toolbar

### Application Logging (Future)
- **Log ID**: Not yet implemented
- **Recommended**: Log all executions to SLG1 (Application Log)
- **What to log**: Timestamp, user, filters applied, row count, execution time

### Authorization (Future)
- **Not yet implemented**: Current version assumes trusted user pool
- **Recommended**: Add AUTHORITY-CHECK for role-based access control

---

## Usage Examples

### Example 1: View All Materials with Stock
**Selection Screen Input**:
- Plant (p_werks): (blank — all plants)
- Material (p_matnr): (blank — all materials)

**Expected Output**:
- ALV displays ALL materials from ALL plants with unrestricted stock
- Columns: MATNR, MAKTX, WERKS, LGORT, LABST, MEINS, BKLAS
- Typical: 1K–10K rows

---

### Example 2: Stock for Specific Plant
**Selection Screen Input**:
- Plant (p_werks): 1000
- Material (p_matnr): (blank)

**Expected Output**:
- ALV displays materials ONLY from plant 1000 with unrestricted stock
- Typical: 100–1K rows (depends on plant size)

---

### Example 3: Stock for Specific Material Across All Plants
**Selection Screen Input**:
- Plant (p_werks): (blank)
- Material (p_matnr): 000000000000000001

**Expected Output**:
- ALV displays material 000000000000000001 across ALL plants/locations
- Typical: 1–10 rows (one row per plant+location combination)

---

### Example 4: Stock for Material in Specific Plant
**Selection Screen Input**:
- Plant (p_werks): 1000
- Material (p_matnr): 000000000000000001

**Expected Output**:
- ALV displays material 000000000000000001 in plant 1000 only
- Typical: 1–3 rows (one per storage location)

---

### Example 5: Material Range by Plant
**Selection Screen Input**:
- Plant (p_werks): 1000 TO 2000
- Material (p_matnr): 000000000000000001 TO 000000000000000100

**Expected Output**:
- ALV displays materials 1–100 across plants 1000–2000
- Typical: 100–1K rows

---

## Performance Characteristics

### Query Execution Time
| Scenario | Row Count | Typical Time | Max Time |
|----------|-----------|--------------|----------|
| All plants, all materials | 5K–10K | 2–3 sec | 5 sec |
| Single plant, all materials | 1K–2K | 1–2 sec | 3 sec |
| All plants, single material | 10–50 | <1 sec | 1 sec |
| Single plant, single material | 1–5 | <1 sec | 1 sec |
| Max rows (15K limit) | 15K | 8–10 sec | 12 sec |

### Resource Requirements
- **Memory**: ~5 MB for 15K rows in ALV buffer
- **Network**: Minimal (single SELECT from local SAP database)
- **CPU**: Low (indexed WHERE clause, simple JOIN)

---

## Error Recovery

### Issue: Long Query Time (>10 seconds)
**Cause**: Large result set, complex filter
**Solution**:
1. Click CTRL+C to cancel query
2. Add more specific filter (plant + material)
3. Reduce date range (if applicable)
4. Re-execute

### Issue: No Results (Empty ALV)
**Cause**: Filter too restrictive, no matching data
**Solution**:
1. Check filter values for typos
2. Remove one filter (try plant only, then material only)
3. Use SE11 to verify material/plant exists
4. Re-execute

### Issue: Database Error Message
**Cause**: Table access denied, connection lost, corrupt data
**Solution**:
1. Note the error message
2. Contact SAP system admin
3. Check table MARA/MARD/MARC access permissions
4. Retry after 5 minutes

---

## Related Reports & Programs

- **SE38**: ABAP Editor (to view/modify ZMAT_STOCK_REPORT source code)
- **SE11**: Data Dictionary (to view MARA, MARD, MARC, MAKT tables)
- **MB51**: Material Document List (purchase/sales transactions)
- **MB52**: Material Stock List (alternative stock report)
- **SLG1**: Application Log Viewer (view execution logs — future)

---

**Generated by IntelligentABAP Skill 5 on 2026-05-27**
