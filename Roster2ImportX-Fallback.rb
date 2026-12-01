#!/usr/bin/env ruby
require 'csv';
require 'date';
require 'pathname';

# Roster file: use the one passed as an argument, or auto-find "Roster.csv"
# in the current working directory.
if ARGV.length >= 1
	rosterPath = ARGV[0];
elsif File.exist?("Roster.csv")
	rosterPath = "Roster.csv";
else
	puts "No roster file supplied and no Roster.csv found in the current folder.";
	puts "Either drop a roster file onto the script, or run it from a folder containing Roster.csv.";
	return;
end

# Read a CSV file and tolerate any of \r\r\n, \r\n, \r, \n line endings
# (Excel-on-Mac saves can produce \r\r\n which CSV.open :auto can't parse).
def read_csv(path)
	text = File.read(path);
	text.gsub!(/\r\n?/, "\n");
	CSV.parse(text, row_sep: "\n");
end

#KP Location,QBO Customer Name,Card ID,NDIS Number,Third Party
CUS_KP_LOCATION = 0;
CUS_QBO_CUSTOMER_NAME = 1;
CUS_CARD_ID = 2;
CUS_NDIS_NUMBER = 3;
CUS_THIRD_PARTY = 4;
CUS_2TO1 = 5;
CUS_PORTAL = 6;
CUSTOMERS = {};
read_csv("Customers1.csv").each do |row|
	if row.length < 5
		next;
	elsif row[CUS_KP_LOCATION] == "KP Location"
		next;
	end;

	kpLocation = row[CUS_KP_LOCATION];
	qboCustomerName = row[CUS_QBO_CUSTOMER_NAME];
	cardId = row[CUS_CARD_ID];
	ndisNumber = row[CUS_NDIS_NUMBER];
	thirdParty = row[CUS_THIRD_PARTY];
	_2to1 = row[CUS_2TO1];
	portal = row[CUS_PORTAL];
	CUSTOMERS[kpLocation] = [ qboCustomerName, cardId, ndisNumber, thirdParty, _2to1, portal ];
end


#KP Product Code,QBO Product Code,Description,Unit Price,Tax Code
PRD_KP_PRODUCT_CODE = 0;
PRD_QBO_PRODUCT_CODE = 1;
PRD_DESCRIPTION = 2;
PRD_UNIT_PRICE = 3;
PRD_TAX_CODE = 4;
PRD_UNIT = 5;
PRD_FILE_GROUP = 6;
PRD_CLAIM_TYPE = 7;
PRODUCTS = {};
read_csv("Products1.csv").each do |row|
	if row.length < 4
		next;
	elsif row[PRD_KP_PRODUCT_CODE] == "KP Product Code"
		next;
	end;

	kpProductCode = row[PRD_KP_PRODUCT_CODE];
	qboProductCode = row[PRD_QBO_PRODUCT_CODE];
	description = row[PRD_DESCRIPTION];
	unitPrice = row[PRD_UNIT_PRICE];
	taxCode = row[PRD_TAX_CODE];
	unit = row[PRD_UNIT];
	fileGroup = row[PRD_FILE_GROUP];
	PRODUCTS[kpProductCode] = [ qboProductCode, description, unitPrice, taxCode, unit, fileGroup ];
end

#Start,End,Employee,Location,Breaks,Shift Length,Work Type,Qualifications,Higher Classification,Notes,Role,Type,Status,Cost
IDX_START = 0;
IDX_END = 1;
IDX_EMPLOYEE = 2;
IDX_LOCATION = 3;
IDX_BREAKS = 4;
IDX_SHIFT_LENGTH = 5;
IDX_WORK_TYPE = 6;
IDX_QUALIFICATIONS = 7;
IDX_HIGHER_CLASSIFICATION = 8;
IDX_NOTES = 9;
IDX_ROLE = 10;
IDX_TYPE = 11;
IDX_STATUS = 12;
IDX_COST = 13;
DATA = {};
Z_SHIFT = [];
read_csv(rosterPath).each do |row|
	if row.length < 14
		next;
	elsif row[IDX_START] == "Start"
		next;
	end

	start = DateTime.strptime(row[IDX_START], "%d/%m/%Y %H:%M");
	finish = DateTime.strptime(row[IDX_END], "%d/%m/%Y %H:%M");
	workType = row[IDX_WORK_TYPE];
	location = row[IDX_LOCATION];
	role = row[IDX_ROLE];
	minutes = ((finish - start) * 24 * 60).to_i;
	notes = row[IDX_NOTES];

	location.slice!("Kith & Kin Association Limited / ");
	# Fallback chain: Role -> Work Type (first 15 chars) -> Notes (first 15 chars).
	# Fallback fields are only used when Role is blank, and only when the first 15
	# characters match a KP Product Code in Products1.csv.
	if !role.nil? && !role.strip.empty?
		roles = role.split();
		role = roles[0];
	elsif !workType.nil? && workType.length >= 15 && PRODUCTS.key?(workType[0, 15])
		role = workType[0, 15];
	elsif !notes.nil? && notes.length >= 15 && PRODUCTS.key?(notes[0, 15])
		role = notes[0, 15];
	else
		next;
	end
	portal = "";

	if location == "Z shift"
		Z_SHIFT.append([ start, location, role, minutes, notes ]);
	else


		fileGroup = "No Product";
		if PRODUCTS.key?(role)
			prd = PRODUCTS[role];
			fileGroup = prd[5].dup;
		end

		if CUSTOMERS.key?(location)
			cus = CUSTOMERS[location];
			_2to1 = cus[CUS_2TO1 - 1];
			portal = cus[CUS_PORTAL - 1].dup;

			if portal.nil? || portal.empty?
				fileGroup = "MYPLACE " << fileGroup.dup;
			else
				fileGroup = portal << " " << fileGroup.dup;
			end

			if !DATA.key?(fileGroup)
				DATA[fileGroup] = {};
			end

			if !_2to1.nil?

				key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":true";
				if DATA[fileGroup].key?(key)
					DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
				else
					DATA[fileGroup][key] = [ start, location, role, minutes, true ];
				end

				key = start.strftime("%Y-%m-%d") << ":" << _2to1 << ":" << role << ":true";
				if DATA[fileGroup].key?(key)
					DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
				else
					DATA[fileGroup][key] = [ start, _2to1, role, minutes, true ];
				end

			else


				key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":false";

				if role == "04_591_0136_6_1"
					minutes = 16.00 * 60;
				end

				if DATA[fileGroup].key?(key)
					DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
				else
					DATA[fileGroup][key] = [ start, location, role, minutes, false ];
				end


			end
		else

			fileGroup = "MYPLACE " << fileGroup.dup;
			if !DATA.key?(fileGroup)
				DATA[fileGroup] = {};
			end

			key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":false";
			if DATA[fileGroup].key?(key)
				DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
			else
				DATA[fileGroup][key] = [ start, location, role, minutes, false ];
			end

		end

		if workType == "Mileage 5km"

			role = "04_590_0125_6_1";
			key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":false";
			minutes = 4.95 * 60;
			if DATA[fileGroup].key?(key)
				DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
			else
				DATA[fileGroup][key] = [ start, location, role, minutes, false ];
			end


		elsif workType == "Mileage 10km"

			role = "04_590_0125_6_1";
			key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":false";
			minutes = 9.90 * 60;
			if DATA[fileGroup].key?(key)
				DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
			else
				DATA[fileGroup][key] = [ start, location, role, minutes, false ];
			end


		elsif workType == "Mileage 20km"

			role = "04_590_0125_6_1";
			key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":false";
			minutes = 19.80 * 60;
			if DATA[fileGroup].key?(key)
				DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
			else
				DATA[fileGroup][key] = [ start, location, role, minutes, false ];
			end

		elsif workType == "Sleep A/L 11pm - 7am"

			role = "01_832_0115_1_1";
			key = start.strftime("%Y-%m-%d") << ":" << location << ":" << role << ":false";
			minutes = 60;
			if DATA[fileGroup].key?(key)
				DATA[fileGroup][key][3] = DATA[fileGroup][key][3] + minutes;
			else
				DATA[fileGroup][key] = [ start, location, role, minutes, false ];
			end

		end




	end
end

inputPath = Pathname.new(rosterPath);


DATA.sort.each do |groupName, groupData|
	outputPath = inputPath.dirname.to_s << Pathname::SEPARATOR_LIST << groupName << " " << inputPath.basename.to_s;

	CSV.open(outputPath, "w") do |csv|
		csv << [ "Service Date", "Product name", "Card ID", "NDIS Number", "Quantity", "Customer name", "Description", "Unit price", "Amount", "Tax code name", "Invoice Date" ];
		groupData.sort.each do |key, data|
			customer = CUSTOMERS[data[1]];
			product = PRODUCTS[data[2]];

			serviceDate = data[0].strftime("%d/%m/%Y");
			customerName = data[1].dup;
			productName = data[2].dup;
			quantity = (data[3].to_f / 60).round(2);
			_2to1 = data[4];
			unitPrice = 0;
			amount = 0;

			cardId = customerName + " missing in Customers1.csv";
			ndisNumber = customerName + " missing in Customers1.csv";
			description = productName + " missing in Products1.csv";
			taxCode = productName + " missing in Products1.csv";

			if !customer.nil?
				cardId = customer[1];
				ndisNumber = customer[2];
				customerName = customer[0];
			end

			if !product.nil?
				productName = product[0];
				description = product[1];
				unitPrice = product[2].to_f;
				taxCode = product[3];
			end

			if _2to1
				unitPrice = (unitPrice / 2).round(2);
			end

			amount = (quantity * unitPrice).round(2);
			csv << [ serviceDate, productName, cardId, ndisNumber, quantity, customerName, description, unitPrice, amount, taxCode, serviceDate ];


		end
	end

end

if Z_SHIFT.length > 0
	outputPath = inputPath.dirname.to_s << Pathname::SEPARATOR_LIST << "Z Shift" << " " << inputPath.basename.to_s;

	CSV.open(outputPath, "w") do |csv|
		csv << [ "Service Date", "Product name", "Card ID", "NDIS Number", "Quantity", "Customer name", "Description", "Unit price", "Amount", "Tax code name", "Invoice Date" ];
		Z_SHIFT.each do |data|
			product = PRODUCTS[data[2]];

			serviceDate = data[0].strftime("%d/%m/%Y");
			customerName = data[4];
			productName = data[2];
			quantity = (data[3].to_f / 60).round(2);
			unitPrice = 0;
			amount = 0;

			cardId = "Z Shift";
			description = productName + " missing in Products1.csv";
			taxCode = productName + " missing in Products1.csv";

			if !product.nil?
				productName = product[0];
				description = product[1];
				unitPrice = product[2].to_f;
				taxCode = product[3];
			end

			amount = (quantity * unitPrice).round(2);
			csv << [ serviceDate, productName, cardId, "", quantity, customerName, description, unitPrice, amount, taxCode, serviceDate ];
		end
	end
end
