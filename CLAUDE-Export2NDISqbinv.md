# qbinvoice.rb — QuickBooks invoice export → NDIS bulk-upload CSV

Client: Kith & Kin (Alfred). Second script in the NDIS billing pipeline. Separate from
Roster2ImportX.rb. Runs on Mac from Terminal / Automator, drag-a-file workflow.

## What it does
- Input: a **QuickBooks invoice export CSV** — 66 columns
  (Id, Invoice number, ... Line: Product name, Line: Quantity, Line: Service date,
  Line: Unit price, ... Custom Field 1/2/3).
- Lookup: `Products.csv`, keyed on **QBO Product Code** (col 1), to determine NDIS unit
  type (QUANTITY vs HOURS).
- Output: a single `NDIS-<inputname>.csv` in NDIS bulk-upload format
  (RegistrationNumber, NDISNumber, SupportsDeliveredFrom/To, SupportNumber,
  ClaimReference, Quantity, Hours, UnitPrice, GSTCode, ...).
- Hardcoded: RegistrationNumber "4050002468", GSTCode "P2". Only writes first 10 of 16
  output columns (AuthorisedBy onward left blank — appears intentional, confirm NDIS
  accepts).

## Column indices it reads (0-based)
- IDX_CLAIM_REFERENCE = 1   (Invoice number)
- IDX_SUPPORT_NUMBER  = 54  (Line: Product name)
- IDX_QUANTITY        = 57  (Line: Quantity)
- IDX_SUPPORTS_DELIVERED = 58 (Line: Service date)
- IDX_UNIT_PRICE      = 60  (Line: Unit price)
- IDX_NDIS_NUMBER     = 63  (Custom Field 1)

## THE REPORTED BUG: "sometimes misses lines — especially TRANSPORT lines"

### Root cause (confirmed by testing Ruby CSV behaviour)
The row-skip guard:
```ruby
if row.length < 66
  puts "Expecting 66 columns but got " << row.length;
  next;          # <-- silently drops the row
```
QuickBooks exports often OMIT trailing columns on transport/mileage lines (no NDIS
number, no custom fields, no service date populated), so those rows come back from the
CSV parser with FEWER than 66 fields. The guard then skips them. Transport lines are the
most likely to have sparse trailing columns, which is exactly why THEY go missing.
Verified: a line with only 60 comma-separated fields parses to length 60 → skipped.
(Note: Ruby CSV does NOT truncate trailing *empty* fields if the commas are present —
so the issue is genuinely MISSING trailing columns, not empty ones.)

### Recommended fix
Pad short rows up to 66 instead of skipping, so the read indices still resolve:
```ruby
if row.length < 66
  # was: next  — pad instead so transport lines aren't dropped
  row << nil until row.length >= 66
end
```
Only skip rows that are genuinely malformed/blank (header, "Id", nil/empty first cell).
After fix: any line with a valid product/quantity gets processed even if QB trimmed its
trailing columns.

### Secondary suspects (rule out with real sample data)
- **Embedded newline in a quoted field** (e.g. a multi-line Line: Description) can split
  one logical row into two when read with a fixed `row_sep "\r\n"` — corrupts/drops rows.
- **LF vs CRLF mismatch**: script forces `row_sep "\r\n"`. If QB exports with plain LF,
  the whole file reads as ONE giant row → near-total failure (not the reported symptom,
  but worth checking the actual file's line endings with `cat -A` / a hex view).

## Other bugs (same family as Roster2ImportX)
1. **CSV.open 3-arg form** `CSV.open(path,"r",{:row_sep=>"\r\n"})` — CRASHES on Ruby 3.x
   (`wrong number of arguments`). Fix to `CSV.open(path,"r",row_sep:"\r\n")`.
2. **Missing `require 'date'`** — uses DateTime.strptime, only requires csv + pathname.
3. **Missing shebang** (`#!/usr/bin/env ruby`).
4. **`row[0].strip()` ordering bug**: the guard checks `row[0].strip() == "Id"` BEFORE
   `row[0].nil?` — if row[0] is nil, `.strip` raises NoMethodError and crashes the run.
   Reorder so the nil/empty checks come first:
   `csvin.lineno < 2 || row[0].nil? || row[0].strip.empty? || row[0].strip == "Id"`.

## To reproduce / test
NEED FROM ALFRED (won't email real data — personal/NDIS): a sample QB invoice export
that includes transport lines, ideally one where lines are known to go missing, PLUS the
correct expected NDIS output. Options if he won't email: synthetic file built to mimic
the QB export shape (esp. transport lines with trimmed trailing columns), or a
screen-share / scrubbed export. A synthetic repro of a transport line with <66 columns
already demonstrates the skip.

## Status
- NOT formally handed over yet — Alfred flagged it; no sample files provided.
- Diagnosis done from code inspection + CSV behaviour testing. Fix is known and small.
- Do NOT ship a fix until reproduced against a real (or representative) sample.
