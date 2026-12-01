#!/usr/bin/env ruby
# Builds a synthetic QB invoice export (66 columns) + matching Products.csv
# for testing Export2NDISx.rb. Hits every edge case from CLAUDE-Export2NDISqbinv.md.

require 'csv'

OUT_DIR = File.dirname(__FILE__)

# ── Products.csv (6 cols: KP Product Code, QBO Product Code, Description, Unit Price, Tax Code, NDIS Unit) ──
# NDIS Unit must be "HOURS" or "QUANTITY" (Export2NDISx vocabulary, distinct from Roster2ImportX's "HOUR"/"EACH").
products = [
  ["KP Product Code","QBO Product Code","Description","Unit Price","Tax Code","NDIS Unit"],
  ["01_011_0107_1_1","01_011_0107_1_1","Assistance With Self-Care","67.56","GST Free","HOURS"],
  ["01_015_0107_1_1","01_015_0107_1_1","Community Participation","65.47","GST Free","HOURS"],
  ["04_591_0136_6_1","04_591_0136_6_1","Group Activities High","80.00","GST Free","HOURS"],
  ["04_590_0125_6_1","04_590_0125_6_1","Activity Based Transport","1.00","GST Free","QUANTITY"],
  ["01_832_0115_1_1","01_832_0115_1_1","Sleepover","280.00","GST Free","QUANTITY"],
  ["07_101_0106_6_3","07_101_0106_6_3","Support Coordination","100.14","GST Free","HOURS"],
]
CSV.open(File.join(OUT_DIR, "Products.csv"), "w", row_sep: "\r\n") do |csv|
  products.each { |r| csv << r }
end

# ── 66-column QB header (exact match to script comments) ──
HEADER = [
  "Id","Invoice number","Total Amt","Home Total Amt","Print Status","Email Status","Balance","Home Balance",
  "Txn Source","Transaction Location Type","Customer name","Customer Id","Apply tax after discount","Class name",
  "Currency","Displayed message","Location","Deposit","Due date","Exchange Rate","Global tax calculation",
  "Statement message","Sales term name","Tracking number","Txn date","Line: Description Type","Shipping Method",
  "Shipping Date","Shipping amount","Txn tax code name","Total tax","Shipping tax code name",
  "Billing address: Line 1","Billing address: Line 2","Billing address: Line 3","Billing address: Line 4",
  "Billing address: Line 5","Billing address: City","Billing address: Country","Billing address: Region",
  "Billing address: Note","Billing address: Postal code","Billing e-mail",
  "Shipping address: Line 1","Shipping address: Line 2","Shipping address: Line 3","Shipping address: Line 4",
  "Shipping address: Line 5","Shipping address: City","Shipping address: Country","Shipping address: Region",
  "Shipping address: Note","Shipping address: Postal code",
  "Line: Amount","Line: Product name","Line: Description","Line: Class name","Line: Quantity",
  "Line: Service date","Line: Tax code name","Line: Unit price","Discount: Amount","Discount: Class name",
  "Custom Field 1","Custom Field 2","Custom Field 3"
]
raise "Header not 66 cols (got #{HEADER.length})" unless HEADER.length == 66

# Indices the script reads (0-based, match Export2NDISx.rb constants)
IDX_ID                  = 0
IDX_INVOICE             = 1
IDX_PRODUCT_NAME        = 54   # IDX_SUPPORT_NUMBER
IDX_QUANTITY            = 57
IDX_SERVICE_DATE        = 58   # IDX_SUPPORTS_DELIVERED
IDX_UNIT_PRICE          = 60
IDX_NDIS_NUMBER         = 63   # Custom Field 1

# Helper: make a full 66-col row, then caller overrides specific cells.
def row(overrides = {})
  r = Array.new(66, "")
  overrides.each { |i, v| r[i] = v }
  r
end

# Build a normal HOURS line (self-care)
def hours_line(id:, invoice:, product:, qty:, date:, price:, ndis:)
  row(
    IDX_ID => id.to_s, IDX_INVOICE => invoice,
    IDX_PRODUCT_NAME => product, IDX_QUANTITY => qty.to_s,
    IDX_SERVICE_DATE => date, IDX_UNIT_PRICE => price.to_s,
    IDX_NDIS_NUMBER => ndis
  )
end

# Build a QUANTITY line (transport / sleepover)
def quantity_line(id:, invoice:, product:, qty:, date:, price:, ndis:)
  hours_line(id: id, invoice: invoice, product: product, qty: qty, date: date, price: price, ndis: ndis)
end

# ── 99 data rows + 1 header = 100 lines exactly ──
rows = []
id = 1
invoice_base = 5000

# Block 1 — 30 plain HOURS rows (Assistance With Self-Care), valid
30.times do |i|
  rows << hours_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "01_011_0107_1_1", qty: 2.5 + (i % 4),
    date: "0#{(i % 9) + 1}/06/2026", price: 67.56,
    ndis: "430000#{100 + i}"
  )
  id += 1
end

# Block 2 — 25 Community Participation HOURS, valid
25.times do |i|
  rows << hours_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "01_015_0107_1_1", qty: 1.0 + (i * 0.25),
    date: "1#{i % 9}/06/2026", price: 65.47,
    ndis: "430000#{200 + i}"
  )
  id += 1
end

# Block 3 — 10 Group Activities HOURS, valid
10.times do |i|
  rows << hours_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "04_591_0136_6_1", qty: 4.0,
    date: "2#{i % 9}/06/2026", price: 80.00,
    ndis: "430000#{300 + i}"
  )
  id += 1
end

# Block 4 — 10 valid Transport (QUANTITY) lines with FULL 66 columns
10.times do |i|
  rows << quantity_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "04_590_0125_6_1", qty: 5.0 + i,
    date: "0#{(i % 9) + 1}/06/2026", price: 1.00,
    ndis: "430000#{400 + i}"
  )
  id += 1
end

# ── EDGE CASES (rest of file) ──

# Edge A — 8 TRANSPORT rows with TRIMMED trailing columns (the reported bug).
# These rows have fewer than 66 fields. Script must NOT silently drop them.
8.times do |i|
  full = quantity_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "04_590_0125_6_1", qty: 3.0 + i,
    date: "1#{(i % 9)}/06/2026", price: 1.00,
    ndis: "430000#{500 + i}"
  )
  # Truncate to 60 cols (drops the last 6: tax-code, unit-price, discount x2, custom fields).
  # Real bug: NDIS number + unit price will be missing — test how script handles.
  # Keep at least the date/qty/product (cols 54,57,58 all <60 so safe).
  # But unit price (col 60) and NDIS (col 63) WILL be empty — that's the realism.
  trimmed = full[0...60]
  rows << trimmed
  id += 1
end

# Edge B — 4 Sleepover (QUANTITY) lines, valid
4.times do |i|
  rows << quantity_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "01_832_0115_1_1", qty: 1.0,
    date: "0#{i + 1}/06/2026", price: 280.00,
    ndis: "430000#{600 + i}"
  )
  id += 1
end

# Edge C — 3 Support Coordination HOURS, valid
3.times do |i|
  rows << hours_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "07_101_0106_6_3", qty: 1.5,
    date: "1#{i + 1}/06/2026", price: 100.14,
    ndis: "430000#{700 + i}"
  )
  id += 1
end

# Edge D — 2 rows with UNKNOWN product code (not in Products.csv).
# Script behaviour: ndisUnit stays "" → BOTH quantity AND time get written (per else branch).
2.times do |i|
  rows << hours_line(
    id: id, invoice: "INV-#{invoice_base + id}",
    product: "99_999_9999_9_9", qty: 2.0,
    date: "0#{i + 5}/06/2026", price: 50.00,
    ndis: "430000#{800 + i}"
  )
  id += 1
end

# Edge E — 1 row with ISO date "2026-06-15" (no slash). Script's date branch is conditional
# on include?("/") so should pass through as-is. Confirm no crash.
rows << hours_line(
  id: id, invoice: "INV-#{invoice_base + id}",
  product: "01_011_0107_1_1", qty: 3.0,
  date: "2026-06-15", price: 67.56,
  ndis: "430000900"
)
id += 1

# Edge F — 1 row with NIL service date (empty cell). Old code would crash on nil.include?.
# Fixed code should handle.
r = hours_line(
  id: id, invoice: "INV-#{invoice_base + id}",
  product: "01_011_0107_1_1", qty: 3.0,
  date: "", price: 67.56, ndis: "430000901"
)
rows << r
id += 1

# Edge G — 1 row with embedded newline inside a quoted Line: Description (col 55).
# Tests whether CSV row_sep "\r\n" tears the row in half.
r = hours_line(
  id: id, invoice: "INV-#{invoice_base + id}",
  product: "01_011_0107_1_1", qty: 2.0,
  date: "05/06/2026", price: 67.56, ndis: "430000902"
)
r[55] = "Multi-line note line1\nline2 still same row"
rows << r
id += 1

# Edge H — 1 row with embedded COMMA inside a quoted field (Customer name).
r = hours_line(
  id: id, invoice: "INV-#{invoice_base + id}",
  product: "01_011_0107_1_1", qty: 2.0,
  date: "06/06/2026", price: 67.56, ndis: "430000903"
)
r[10] = "Smith, John (Jr.)"
rows << r
id += 1

# Edge I — 1 row with EMPTY first cell (Id). Should be SKIPPED by guard.
r = hours_line(
  id: id, invoice: "INV-#{invoice_base + id}",
  product: "01_011_0107_1_1", qty: 2.0,
  date: "07/06/2026", price: 67.56, ndis: "430000904"
)
r[IDX_ID] = ""  # blank Id → skip
rows << r
id += 1

# Edge J — 1 totally blank row (all empty). Should be SKIPPED.
rows << Array.new(66, "")

# Edge K — 1 row with truly EXTREME truncation (only 5 cols).
# Should be padded — but Quantity/product/date will be nil → minutes=0, time="0:00".
rows << ["999", "INV-9999", "100.00", "100.00", "Not Printed"]

puts "Total data rows built: #{rows.length} (target ~99 to make 100 lines with header)"

# Write multiple QB export CSVs with different filenames (mimics monthly exports
# where the timestamp in the filename changes). Each writes the same 99 data rows.
filenames = [
  "Export_Invoice_06.25.2026_23-33-02.csv",
  "Export_Invoice_07.15.2026_09-12-44.csv",
  "Export_Invoice_08.01.2026_14-05-19.csv",
  "Export_Invoice_09.30.2026_18-47-03.csv",
  "Export_Invoice_FY2026_Q4_summary.csv",
]
filenames.each do |fname|
  out_path = File.join(OUT_DIR, fname)
  CSV.open(out_path, "w", row_sep: "\r\n") do |csv|
    csv << HEADER
    rows.each { |r| csv << r }
  end
  total_lines = File.read(out_path).split("\r\n").length
  puts "Wrote #{fname} (#{total_lines} lines incl header)"
end
puts "Products.csv written to #{File.join(OUT_DIR, 'Products.csv')}"
