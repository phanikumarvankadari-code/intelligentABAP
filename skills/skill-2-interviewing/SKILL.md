# Skill 2 — Interviewing

## Purpose
Conduct a structured requirements interview via Q&A, filling in every blank field in the requirements stub created by Skill 1. One block at a time, confirm before moving on.

---

## Input
- **`workspace/ticket<TICKET_ID>/inputs/requirements.md`** — stub from Skill 1 with Jira metadata + blank technical fields

## Output
- **`workspace/ticket<TICKET_ID>/inputs/requirements.md`** — fully completed, zero blank fields

---

## Interview Structure

The interview runs in **4 blocks** (sequential). After each block, display the filled-in answers and ask: **"Correct? (yes/no)"**. Only move to the next block after confirmation.

---

### Block 1: Object Basics (7 questions)

**Goal**: Define what we're building, and plan for deployment.

```
1. What type of ABAP object?
   (Choose one: PROG = Program, FUNC = Function, CLAS = Class, REPT = Report)

2. What should the object be named?
   (Must start with Z, max 30 chars total. Examples: ZMAT_STOCK_REPORT, ZCL_STOCK_HANDLER)

3. Which package will this object live in?
   (Examples: $TMP = temporary/development, Z_REPORTS, Z_STOCK, ZPROD, etc.)

4. In one sentence, what's the purpose of this object?
   (Example: "Fetch and display material stock levels across all plants")

5. Who will use this object? (end user, integration, internal, etc.)

6. Will this object be transported to production, or stay in development?
   (Yes = need a Transport Request, No = $TMP package only)

7. If yes to Q6, which transport request (TR) or transport group should this go into?
   (Example: "PROD100", "K912345", or "standard maintenance window", or "TBD" if unknown)
```

After answering all 7, show:
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  BLOCK 1 SUMMARY — Object Basics
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Object Type      : PROG
Object Name      : ZMAT_STOCK_REPORT
Package          : Z_REPORTS
Purpose          : Fetch and display material stock levels
Users            : Finance team, inventory managers
Production TR    : Yes
Transport Req    : PROD100
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Correct? (yes/no)
```

Wait for confirmation before continuing to Block 2.

---

### Block 2: Business Logic (5 questions)

**Goal**: Understand what the object does.

```
1. What is the main business function?
   (Example: "Retrieve current stock quantities for a given material")

2. Are there any data validations needed?
   (Examples: material must exist, plant must be active, etc.)

3. Are there any calculations or transformations?
   (Examples: sum by plant, apply tax factor, calculate weighted average, etc.)

4. Is this a single-step operation or a multi-step workflow?
   (Example: validate input → fetch data → calculate → post results)

5. How should errors be handled?
   (Examples: log to file, send email, show popup, raise exception, etc.)
```

After answering all 5, show the summary and wait for confirmation.

---

### Block 3: Data Access (5 questions)

**Goal**: Understand which tables and fields we need.

```
1. Which table(s) will be the primary data source?
   (Examples: MARA = materials master, MARD = material warehouse, MARC = plant data)

2. Which fields are absolutely required for the output?
   (Examples: MATNR (material), MAKTG (description), LABST (stock quantity))

3. What filtering is needed?
   (Examples: WHERE MTART = 'FERT' (finished goods), WERKS = '1000' (plant), LVORM = ' ' (not deleted))

4. What volume of data are we handling?
   (Small = <100 rows, Medium = 100-10K, Large = >10K rows)

5. Will this object need to write/update data, or only read?
   (Yes/No, and if yes, which operation: INSERT, UPDATE, DELETE, MODIFY)
```

After answering all 5, show the summary and wait for confirmation.

---

### Block 4: Edge Cases & Performance (5 questions)

**Goal**: Handle the non-happy-path scenarios and ensure performance.

```
1. What's the maximum expected record count at runtime?
   (Give a number, e.g., "50,000 materials per month")

2. Are there any timeout or performance concerns?
   (Examples: must complete in <5 seconds, monthly batch runs, real-time API, etc.)

3. Are any fields sensitive or restricted?
   (Examples: cost data (confidential), cost center (restricted to finance), salary (HR only))

4. Will unit tests be needed?
   (Yes/No. If CLAS object, strongly recommend yes.)

5. Any additional context or edge cases we should know about?
   (Examples: handles deleted records, works with multiple currencies, supports archival, etc.)
```

After answering all 5, show the final summary and wait for confirmation.

---

## Final Step: Write Completed Requirements

Once all 4 blocks are confirmed, **update `workspace/ticket<TICKET_ID>/inputs/requirements.md`** with all answers and confirm:

```
✅ All 20 questions answered
✅ Zero blank fields remaining
✅ File saved: workspace/ticket<TICKET_ID>/inputs/requirements.md
✅ Ready for Skill 3 (ABAP Code Creation)
```

---

## How to Invoke This Skill

```
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticket<TICKET_ID>/inputs/requirements.md
```

Replace `<TICKET_ID>` with the ticket ID from Skill 1.

**Example:**
```
Read skills/skill-2-interviewing/SKILL.md and interview me about workspace/ticketKAN-1/inputs/requirements.md
```

---

## Notes

- Ask one question at a time within each block (improves clarity)
- After each block, show a summary box with the answers
- Only proceed to next block after user confirms
- If an answer is vague, ask a follow-up clarification question
- Keep answers concise (1–3 sentences per question)
- **Transport & Package Info**: Collected in Block 1 Q3, Q6–Q7. Pass these to Skill 4 via metadata for proper deployment planning.
