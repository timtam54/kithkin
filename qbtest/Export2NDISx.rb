#!/usr/bin/env ruby
require 'csv';
require 'date';
require 'pathname';

# Find input files: use ARGV if given, otherwise auto-find every .csv in the
# script's folder except lookup files (Products.csv, Products1.csv, Customers1.csv),
# any previously-generated NDIS-*.csv outputs, and hidden files.
EXCLUDED_NAMES = ["Products.csv", "Products1.csv", "Customers1.csv"]
script_dir = File.dirname(File.expand_path(__FILE__))

if ARGV.length >= 1
	input_files = ARGV
else
	input_files = Dir.glob(File.join(script_dir, "*.csv")).reject do |path|
		name = File.basename(path)
		name.start_with?(".") || name.start_with?("NDIS-") || EXCLUDED_NAMES.include?(name)
	end.sort
end

if input_files.empty?
	puts "No input CSV files found in #{script_dir}";
	puts "(Excluded: Products.csv, NDIS-*.csv, hidden files)";
	return;
end

puts "Processing #{input_files.length} file(s): #{input_files.map { |f| File.basename(f) }.join(', ')}";


#KP Product Code,QBO Product Code,Description,Unit Price,Tax Code
PRD_KP_PRODUCT_CODE = 0;
PRD_QBO_PRODUCT_CODE = 1;
PRD_DESCRIPTION = 2;
PRD_UNIT_PRICE = 3;
PRD_TAX_CODE = 4;
PRD_NDIS_UNIT = 5;
PRODUCTS = {};
CSV.open(File.join(script_dir, "Products.csv"), "r", row_sep: "\r\n").each do |row|
	if row.length < 6
		next;
	elsif row[PRD_KP_PRODUCT_CODE] == "KP Product Code"
		next;
	end;

	kpProductCode = row[PRD_KP_PRODUCT_CODE];
	qboProductCode = row[PRD_QBO_PRODUCT_CODE];
	description = row[PRD_DESCRIPTION];
	unitPrice = row[PRD_UNIT_PRICE];
	taxCode = row[PRD_TAX_CODE];
	ndisUnit = row[PRD_NDIS_UNIT];
	PRODUCTS[qboProductCode] = [ qboProductCode, description, unitPrice, taxCode, ndisUnit ];
end


#Id,Invoice number,Total Amt,Home Total Amt,Print Status,Email Status,Balance,Home Balance,Txn Source,Transaction Location Type,Customer name,Customer Id,Apply tax after discount,Class name,Currency,Displayed message,Location,Deposit,Due date,Exchange Rate,Global tax calculation,Statement message,Sales term name,Tracking number,Txn date,Line: Description Type,Shipping Method,Shipping Date,Shipping amount,Txn tax code name,Total tax,Shipping tax code name,Billing address: Line 1,Billing address: Line 2,Billing address: Line 3,Billing address: Line 4,Billing address: Line 5,Billing address: City,Billing address: Country,Billing address: Region,Billing address: Note,Billing address: Postal code,Billing e-mail,Shipping address: Line 1,Shipping address: Line 2,Shipping address: Line 3,Shipping address: Line 4,Shipping address: Line 5,Shipping address: City,Shipping address: Country,Shipping address: Region,Shipping address: Note,Shipping address: Postal code,Line: Amount,Line: Product name,Line: Description,Line: Class name,Line: Quantity,Line: Service date,Line: Tax code name,Line: Unit price,Discount: Amount,Discount: Class name,Custom Field 1,Custom Field 2,Custom Field 3
# 1  = A  = Id,
# 2  = B  = Invoice number,
# 3  = C  = Total Amt,
# 4  = D  = Home Total Amt,
# 5  = E  = Print Status,
# 6  = F  = Email Status,
# 7  = G  = Balance,
# 8  = H  = Home Balance,
# 9  = I  = Txn Source,
# 10 = J  = Transaction Location Type,
# 11 = K  = Customer name,
# 12 = L  = Customer Id,
# 13 = M  = Apply tax after discount,
# 14 = N  = Class name,
# 15 = O  = Currency,
# 16 = P  = Displayed message,
# 17 = Q  = Location,
# 18 = R  = Deposit,
# 19 = S  = Due date,
# 20 = T  = Exchange Rate,
# 21 = U  = Global tax calculation,
# 22 = V  = Statement message,
# 23 = W  = Sales term name,
# 24 = X  = Tracking number,
# 25 = Y  = Txn date,
# 26 = Z  = Line: Description Type,
# 27 = AA = Shipping Method,
# 28 = AB = Shipping Date,
# 29 = AC = Shipping amount,
# 30 = AD = Txn tax code name,
# 31 = AE = Total tax,
# 32 = AF = Shipping tax code name,
# 33 = AG = Billing address: Line 1,
# 34 = AH = Billing address: Line 2,
# 35 = AI = Billing address: Line 3,
# 36 = AJ = Billing address: Line 4,
# 37 = AK = Billing address: Line 5,
# 38 = AL = Billing address: City,
# 39 = AM = Billing address: Country,
# 40 = AN = Billing address: Region,
# 41 = AO = Billing address: Note,
# 42 = AP = Billing address: Postal code,
# 43 = AQ = Billing e-mail,
# 44 = AR = Shipping address: Line 1,
# 45 = AS = Shipping address: Line 2,
# 46 = AT = Shipping address: Line 3,
# 47 = AU = Shipping address: Line 4,
# 48 = AV = Shipping address: Line 5,
# 49 = AW = Shipping address: City,
# 50 = AX = Shipping address: Country,
# 51 = AY = Shipping address: Region,
# 52 = AZ = Shipping address: Note,
# 53 = BA = Shipping address: Postal code,
# 54 = BB = Line: Amount,
# 55 = BC = Line: Product name,
# 56 = BD = Line: Description,
# 57 = BE = Line: Class name,
# 58 = BF = Line: Quantity,
# 59 = BG = Line: Service date,
# 60 = BH = Line: Tax code name,
# 61 = BI = Line: Unit price,
# 62 = BJ = Discount: Amount,
# 63 = BK = Discount: Class name,
# 64 = BL = Custom Field 1,
# 65 = BM = Custom Field 2,
# 66 = BN = Custom Field 3

#into

#RegistrationNumber
#NDISNumber = 64 = BL = Custom Field 1
#SupportsDeliveredFrom = 59 = BG = Line: Service date
#SupportsDeliveredTo = 59 = BG = Line: Service date
#SupportNumber = 55 = BC = Line: Product name
#ClaimReference = 2 = B = Invoice number
#Quantity = 58 = BF = Line: Quantity
#Hours =
#UnitPrice = 61 = BI = Line: Unit price
#GSTCode = P2
#AuthorisedBy,ParticipantApproved,InKindFundingProgram,ClaimType,CancellationReason,ABN of Support Provider
IDX_NDIS_NUMBER = 63;
IDX_SUPPORTS_DELIVERED = 58
IDX_SUPPORT_NUMBER = 54;
IDX_CLAIM_REFERENCE = 1;
IDX_QUANTITY = 57;
IDX_UNIT_PRICE = 60;

input_files.each do |input_file|
	inputPath = Pathname.new(input_file);
	outputPath = inputPath.dirname.to_s << Pathname::SEPARATOR_LIST << "NDIS-" << inputPath.basename.to_s;
	puts "";
	puts "Reading: #{inputPath.basename}";
	puts "Writing: #{File.basename(outputPath)}";

	CSV.open(outputPath, "w") do |csvout|
		csvout << [ "RegistrationNumber", "NDISNumber", "SupportsDeliveredFrom", "SupportsDeliveredTo", "SupportNumber", "ClaimReference", "Quantity", "Hours", "UnitPrice", "GSTCode", "AuthorisedBy", "ParticipantApproved", "InKindFundingProgram", "ClaimType", "CancellationReason", "ABN of Support Provider" ];

		csvin = CSV.open(input_file, "r", row_sep: "\r\n", headers: false);
		csvin.each do |row|
			if csvin.lineno < 2 || row[0].nil? || row[0].strip.empty? || row[0].strip == "Id"
				next;
			end

			if row.length < 66
				puts "  Line #{csvin.lineno}: only #{row.length} columns (padding to 66) — invoice #{row[IDX_CLAIM_REFERENCE]}";
				row << nil until row.length >= 66
			end

			ndisNumber = row[IDX_NDIS_NUMBER];
			supportsDelivered = row[IDX_SUPPORTS_DELIVERED];
			if !supportsDelivered.nil? && supportsDelivered.include?("/")
				supportsDelivered = DateTime.strptime(supportsDelivered, "%d/%m/%Y").strftime("%Y-%m-%d");
			end
			supportNumber = row[IDX_SUPPORT_NUMBER];
			claimReference = row[IDX_CLAIM_REFERENCE];
			quantity = row[IDX_QUANTITY].to_f;
			minutes = (quantity * 60).to_i;
			hours = (minutes / 60).to_i;
			minutes = (minutes % 60).to_i;
			time = "%d:%02d" % [ hours, minutes ];
			unitPrice = row[IDX_UNIT_PRICE];

			ndisUnit = "";
			product = PRODUCTS[supportNumber];
			if !product.nil?
				ndisUnit = product[PRD_NDIS_UNIT - 1].strip().upcase();
				if ndisUnit == "QUANTITY"
					time = nil;
				elsif ndisUnit == "HOURS"
					quantity = nil;
				else
					quantity = nil;
					time = nil;
				end
			end

			csvout << [ "4050002468", ndisNumber, supportsDelivered, supportsDelivered, supportNumber, claimReference, quantity, time, unitPrice, "P2" ];
		end
	end
end
