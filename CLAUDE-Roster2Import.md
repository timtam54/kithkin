# Kith & Kin — NDIS Billing Scripts (Client: Alfred, ref by James @ CloudThree)

Context for working on these Ruby scripts. Client is Kith & Kin Association Limited
(disability/NDIS provider). Scripts run on Macs, invoked from Terminal. Rate $80/hr,
invoice monthly/fortnightly. Client won't email real data (personal/NDIS data), so all
testing uses synthetic sample files (in this folder).

## The two scripts (separate tools, different points in the billing pipeline)

### 1. Roster2ImportX.rb  — ACTIVE JOB (this folder)
- Input: a **roster CSV** (14 cols: Start, End, Employee, Location, Breaks, Shift Length,
  Work Type, Qualifications, Higher Classification, Notes, Role, Type, Status, Cost).
  Passed as ARGV[0]: `ruby Roster2ImportX.rb Roster.csv`
- Lookups: `Customers1.csv` and `Products1.csv` (renamed from Customers/Products per client).
- Output: MULTIPLE CSVs split by file-group (e.g. "MYPLACE CORE Roster.csv",
  "MYPLACE PORTAL CORE Roster.csv", "MYPLACE GROUP Roster.csv"), plus "Z Shift Roster.csv".
- Client confirmed: keep it reading **CSV, not xlsx** ("simpler the better"). Do NOT add roo.

### 2. qbinvoice.rb — NEXT JOB (not in this folder yet)
- Input: QuickBooks invoice export (66 cols). Output: single "NDIS-" prefixed CSV in
  NDIS bulk-upload format. Uses Products lookup only.
- Reported issue: "misses a few rows sometimes." Not yet diagnosed.
- Likely culprits to check: strict `row.length < 66` skip silently drops short rows;
  `row[0].strip()` will crash/misbehave if row[0] is nil. Need a real sample input +
  known-good output (ideally one showing missing rows) to reproduce.

## Bugs found & fixed in Roster2ImportX.rb (apply same checks to qbinvoice.rb)

1. **CSV.open 3-arg form breaks on modern Ruby.** Original used
   `CSV.open(path, "r", { :row_sep => "\r\n" })` — throws
   `wrong number of arguments (given 3, expected 1..2)` on Ruby 3.x.
   Only works on old Apple system Ruby (2.6). FIXED to merged form:
   `CSV.open(path, "r", row_sep: "\r\n")` — works on both old and new Ruby.
   ACTION: run `ruby --version` on each of the 3 Macs before deploy. If any are
   newer than 2.6, only the fixed version runs.

2. **Missing `require 'date'`.** Script uses `DateTime.strptime` but only required
   'csv' and 'pathname'. Worked by luck on old Ruby. FIXED: added `require 'date'`.

3. **Missing shebang.** Original had a placeholder comment. FIXED: `#!/usr/bin/env ruby`.

## Key logic notes (Roster2ImportX)

- PRODUCTS keyed on **KP Product Code** (col 0). Roster `Role` is `.split()` — only the
  FIRST token is used as the product key. So Role = "01_011_0107_1_1 SelfCare" → key
  "01_011_0107_1_1".
- CUSTOMERS keyed on **KP Location** (col 0), matched against roster Location AFTER
  stripping the "Kith & Kin Association Limited / " prefix.
- 2-to-1 shift: if customer's 2to1 column is non-empty, shift splits into TWO billing
  lines (the customer + the named 2to1 partner), each at HALF unit price.
- Special role `04_591_0136_6_1` forces minutes = 16h regardless of actual shift length.
- Work Type add-ons append extra lines: "Mileage 5km/10km/20km" → role 04_590_0125_6_1
  (4.95/9.90/19.80 units); "Sleep A/L 11pm - 7am" → role 01_832_0115_1_1.
- Location == "Z shift" → routed to separate Z Shift output file.
- Unknown customer/product → falls through to "missing in Customers.csv/Products.csv"
  placeholder text in output (note: placeholder still says "Customers.csv" not
  "Customers1.csv" — cosmetic, could update).

## Test files (in this folder)
- Roster.csv — 8 shifts covering every path (plain, portal, 2-to-1, mileage, 16h group
  role, sleepover, Z-shift, unknown customer).
- Customers1.csv — 4 customers (incl. one portal, one 2-to-1).
- Products1.csv — products referenced by the test shifts.
- All data files use **CRLF** line endings (script requires `\r\n`). The .rb file itself
  uses LF (to avoid Ruby \r warnings).

## To test
```
ruby Roster2ImportX.rb Roster.csv
```
Verified output (Ruby 3.2, Linux): 2-to-1 splits to two half-price lines, group role
forces 16h (1280.00), mileage/sleepover add lines, portal customer routes to own file,
unknown customer shows missing placeholders, Z-shift to own file. RE-TEST ON A REAL MAC
with the actual Ruby version before shipping to client.

## What Alfred actually requested (Roster2Import) — his stated scope
1. Make it run from Terminal.
2. Read Customers1.csv (not Customers.csv) and Products1.csv (not Products.csv).
3. Read the roster as normal — originally said "Roster.xlsx" but then confirmed CSV is
   fine ("simpler the better"), so: read roster CSV.
He did NOT ask for bug fixes. The CSV.open Ruby-3 fix and the missing `require 'date'`
were found during testing and are needed for it to run on a modern Mac — beyond his
stated ask. Status: his three requests are DONE, plus robustness fixes.

## UNANSWERED QUESTIONS (need Alfred / need checking on-site)
1. **Invocation method** — does he want to pass the file each time
   (`ruby Roster2ImportX.rb Roster.csv`) or have the script auto-find "Roster.csv" in the
   folder? His "files will be in a folder" wording hints at auto-find. UNCONFIRMED.
   Current version takes file as ARGV[0].
2. **Ruby version on the 3 Macs** — unknown. Run `ruby --version` on each on-site.
   Determines whether original would have run; confirms fixed version is required.
3. **Disclose the bug fixes?** — decide whether/how to tell Alfred the script had latent
   issues beyond his ask (Ruby-version crash, missing require). He wants to "learn about
   scripts" so a short plain note may be welcome.
4. **qbinvoice missing-rows** — not formally handed over yet. Needs a sample input +
   known-good output to reproduce. He WON'T email real data (personal/NDIS), so resolve
   how: synthetic sample, scrubbed/anonymised data, or screen-share session.
5. **"Missing in Customers.csv" placeholder text** — still references old filenames, not
   Customers1.csv/Products1.csv. Cosmetic. Update? (not asked by client)

## Next actions
- Email modified script (+ optionally sample files) to Alfred for his testing.
- Ask question #1 (invocation method) in that email.
- Re-test on a real Mac with its actual Ruby version before shipping.

---

## Session 2025-07-03 — Products (NDIS code) fallback request

### File reconciliation
Alfred sent `Roster2ImportXAlfred.rb` (Downloads, 8719 bytes, CRLF). Compared against
the working `Roster2ImportX.rb` in this folder (8405 bytes, LF): **byte-identical after
line-ending normalisation** — the 314-byte size difference is just `\r` on each line.
So Alfred is on the same fixed script we already prepared; nothing new from him code-wise.
All four Session-1 fixes (shebang, `require 'date'`, `CSV.open` keyword form,
Customers1/Products1 filenames) are present in his copy. Safe to keep editing the
root LF version.

### New client request (verbatim from Alfred)
> Can we create a modified version of the Roster2ImportX.rb script … To pull the NDIS
> codes (Products) from: **Roles** but if "No Role" / NDIS code is there; then pull from
> **Work Type**; but if no NDIS are there; then pull from the **first 15 characters in Notes**.

Fallback chain: Role → Work Type → Notes[0,15].

### Tim's provisional answers to my clarifying questions (before we paused to email Alfred)
1. **Role-fallback trigger** — treat as "no NDIS code" if the Role field doesn't contain
   text matching the NDIS pattern `\d{2}_\d{3}_\d{4}_\d_\d`, OR contains a pattern-shaped
   code that isn't in Products1.csv. (Tim's read of Alfred's intent: "if it contains
   anything like `11_111_1111_1_1` format, use that as NDIS code.") — **provisional, sent
   to Alfred for confirmation.**
2. **Work Type lookup** — treat cell value as-is against Products1.csv KP Product Code.
   (But note: sample roster shows Work Type currently holds "Normal", "Mileage 5km",
   "Sleep A/L 11pm - 7am" — no NDIS codes. Unclear whether Alfred's real rosters differ.
   Sent to Alfred for confirmation.)
3. **Notes lookup** — take `notes[0,15]`, strip whitespace, look up against Products1.csv.
   NDIS codes are exactly 15 chars so this fits neatly.
4. **fileGroup routing** — yes, if fallback resolves to a product, use that product's
   File Group for output-file routing (same as Role does today). Keeps behaviour consistent.
5. **Unknown code in Role** — if Role contains an NDIS-shaped code but it's not in
   Products1.csv, fall back to Work Type/Notes (don't stop at Role and emit
   "missing in Products.csv" as today). Recommended and Tim confirmed.

### Why we paused — Alfred won't send real data
Sample roster (`output/Roster.csv`) shows Work Type only ever containing
"Normal"/"Mileage Nkm"/"Sleep A/L …" — no NDIS codes. So the request as written doesn't
match the test data we have. Rather than guess, Tim emailed Alfred asking for:
- 5–10 example values from the **Role** column (incl. blank/"no role" cases).
- Every distinct value from **Work Type** (esp. any containing NDIS codes).
- 5–10 examples from **Notes** showing where the code sits (start? preceded by text?
  always exactly 15 chars?).
- Plus 4 specific yes/no questions covering the assumptions above.

Column-values ask sidesteps PII — Alfred can list cell contents without any row context
(no employee/customer/date attached).

### Status
**Blocked pending Alfred's reply** with column examples and answers. Do NOT code the
fallback yet — the sample data doesn't match the spec, so any implementation is guessing
until Alfred confirms what Work Type/Notes actually contain in his real rosters.

### 2026-07-03 update — Alfred replied, fallback implemented in a copy
Alfred sent back sample Roster.csv + Products1.csv (Downloads folder, PII-safe) and
answered:
- **Work Type fallback** only when Role is **blank** (not when Role has a pattern-shaped
  code that isn't in Products1 — his caps: "ONLY WHEN ROLE IS BLANK").
- **Work Type NDIS code** may be embedded in a longer string of varying length — use
  **first 15 chars** (same treatment as Notes).
- **Notes** — first 15 chars is fine, no full-field scan needed.
- **fileGroup routing** — "not sure, what does the current script do" → keep consistent
  with Role's current behavior (product lookup drives fileGroup).
- **"Least number of changes"** was his explicit ask.

Deliverable: `Roster2ImportX-Fallback.rb` (COPY, not modification of original —
Tim asked for a separate file). Diff from original is confined to the top of the
per-row loop:
- Removed `elsif row[IDX_ROLE].nil? next` early skip.
- Replaced `roles = role.split(); role = roles[0]` with a 4-branch if/elsif/else:
  1. Role present → use first token (original behavior).
  2. Else Work Type ≥15 chars AND `workType[0,15]` in PRODUCTS → use it.
  3. Else Notes ≥15 chars AND `notes[0,15]` in PRODUCTS → use it.
  4. Else `next` (mirrors original skip for missing Role).
- Dropped the unused `roleDescription = roles[1]` line.

Design choice worth remembering: the fallback also gates on `PRODUCTS.key?(...)`,
not just extracting the string. Rationale — Alfred said the code is always 15 chars,
so if the extracted 15 chars aren't a real product, it wasn't an NDIS code and we
shouldn't emit a garbage row for the shift. This preserves original "skip unbookable"
behavior for rows that previously had nil Role.

Verified: on Alfred's sample, output is byte-identical to the original script (his
sample happens to have no blank-Role shifts with NDIS-code-in-WorkType/Notes, so
fallback isn't exercised — but nothing regresses). Synthetic 4-shift test exercised
all four branches and got the expected outputs.

Note on Alfred's sample data: it arrived with `\r\r\n` line endings (Excel-on-Mac
artifact). Script expects `\r\n` and crashes on `\r\r\n`. Normalized before testing
via `perl -pi -e 's/\r\r\n/\r\n/g'`. Not our bug to fix, but flag if he reports it.

Not modified: original `Roster2ImportX.rb` untouched. Alfred can compare/A-B test.

### 2026-07-04 — additional fixes to Roster2ImportX-Fallback.rb before shipping
Tim asked "what other issues are there" — reviewed script, then he said fix them all.

**Fixed in `Roster2ImportX-Fallback.rb` (still not touching original):**

1. **`\r\r\n` line-ending crash.** Alfred's Downloads/Roster.csv has double-CR endings
   (Excel-on-Mac artifact). Original & fallback both crashed with
   `CSV::MalformedCSVError`. `row_sep: :auto` doesn't help — Ruby CSV can't parse
   `\r\r\n` in any mode. Fix: added `read_csv(path)` helper at top of file that
   reads the whole file, normalizes `\r\r?\n` → `\n` in-memory via
   `text.gsub!(/\r\n?/, "\n")`, and returns `CSV.parse(text, row_sep: "\n")`.
   All three `CSV.open(..., row_sep: "\r\n").each` calls (Customers/Products/roster)
   replaced with `read_csv(...).each`.

2. **Placeholder filenames.** Output "missing in Customers.csv" / "missing in
   Products.csv" — corrected to `Customers1.csv` / `Products1.csv`. Four strings
   in the main output block, two in the Z Shift block.

3. **String-mutation double-append bug.** Lines like
   `cardId = customerName << " missing in Customers.csv"` used `<<` which mutates
   `customerName` in place. Then `ndisNumber = customerName << "…"` mutated it
   AGAIN, appending the phrase twice. Result: "Foo missing in Customers.csv missing
   in Customers.csv" everywhere including in the Customer Name column itself.
   Fix: `<<` → `+` (non-mutating) for all four placeholder assignments in main
   block and both in Z Shift block. Verified: Customer Name column now shows plain
   `"Foo"`, Card ID/NDIS Number show `"Foo missing in Customers1.csv"` once.

4. **Auto-find `Roster.csv`.** Tim recalled that the OTHER script (Export2NDISx.rb)
   auto-finds CSVs. Confirmed: Export2NDISx auto-scans every CSV in its folder
   (except Products.csv and prior NDIS-* outputs). Roster script previously
   REQUIRED `ARGV[0]`. Added: if no ARG, look for `Roster.csv` in current dir;
   else print a clear "no roster file supplied" message and exit. `ARGV[0]`
   references replaced with new `rosterPath` variable.

**Not fixed** (would be scope creep — Alfred said "least changes"):
- `row.length < 14` silent skip
- `DateTime.strptime` crashes on bad dates (no rescue)
- `location.slice!` mutates cell
- Group role `04_591_0136_6_1` hardcoded 16h
- Portal path may not exercise mileage/sleep add-on for 2-to-1 shifts
- No customer-lookup verification for 2to1 partner name

Verified end-to-end:
- `newrostertest/Roster.csv` (raw `\r\r\n`) — no longer needs pre-normalisation, runs
  cleanly, produces expected 3 output files.
- `demorostertest/Roster.csv` (Tim asked for synthetic demo) — 8 shifts exercising
  all fallback branches (A: Role hit, B/C/D: Work Type hit, E/F/G: Notes hit,
  H: all-blank skipped). Output correct in `MYPLACE SIL & CA Roster.csv` (5 rows)
  and `MYPLACE Centre Roster.csv` (1 row). Location: `/Users/timhams/Documents/KithKin/demorostertest/`.

**Email drafted to Alfred** (session context; not yet sent by Tim as of end of session):
subject "Roster2ImportX — fallback version + a few fixes". Attaches
`Roster2ImportX-Fallback.rb`. Explains: 3-field fallback logic, the three bug
fixes above, and the auto-find/`cd` + drag-folder-onto-Terminal tip mirroring
what Tim wrote to Alfred previously about Export2NDISx.rb.

### Superseded implementation sketch (kept for reference)
Original plan was `extract_ndis_code` regex + `resolve_product` helper scanning any
position in each field. Not what shipped — Alfred's answers (2026-07-03) narrowed
the spec to "first 15 chars only" and "only when Role blank", so the fallback
became a simple 4-branch if/elsif inline, no regex needed. See 2026-07-03 and
2026-07-04 entries above for what actually shipped.
