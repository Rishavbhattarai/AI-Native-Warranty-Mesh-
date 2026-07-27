// Seeds demo data for the Warranty Claims Management app.
// Destructive: purges existing records of these 5 objects before reseeding.
// Intended for the dedicated dev/scratch org only — never run against a shared org.

System.debug('--- Warranty Claims Management: seed data start ---');

delete [SELECT Id FROM Claim_Line_Item__c];
delete [SELECT Id FROM Claim__c];
delete [SELECT Id FROM Warranty__c];
delete [SELECT Id FROM Technician__c];
delete [SELECT Id FROM Product__c];

// 1. Products
Product__c dishwasher = new Product__c(
    Name = 'Compact Dishwasher',
    Model_Number__c = 'DW-2200',
    Category__c = 'Appliance',
    Description__c = 'Compact under-counter dishwasher, stainless interior.'
);
Product__c compressor = new Product__c(
    Name = 'Industrial Air Compressor',
    Model_Number__c = 'AC-500X',
    Category__c = 'Equipment',
    Description__c = '5 HP rotary screw air compressor for shop floor use.'
);
Product__c lathe = new Product__c(
    Name = 'CNC Lathe',
    Model_Number__c = 'CNC-9000',
    Category__c = 'Machinery',
    Description__c = 'Precision CNC lathe for metal fabrication.'
);
insert new List<Product__c>{ dishwasher, compressor, lathe };

// 2. Technicians (two in Northeast to exercise workload balancing later)
Technician__c techNortheast1 = new Technician__c(
    Name = 'Alex Rivera', Region__c = 'Northeast',
    Email__c = 'alex.rivera@example.com', Phone__c = '617-555-0110'
);
Technician__c techNortheast2 = new Technician__c(
    Name = 'Jordan Blake', Region__c = 'Northeast',
    Email__c = 'jordan.blake@example.com', Phone__c = '617-555-0111'
);
Technician__c techMidwest = new Technician__c(
    Name = 'Sam Whitfield', Region__c = 'Midwest',
    Email__c = 'sam.whitfield@example.com', Phone__c = '312-555-0122'
);
Technician__c techWest = new Technician__c(
    Name = 'Taylor Nguyen', Region__c = 'West',
    Email__c = 'taylor.nguyen@example.com', Phone__c = '415-555-0133'
);
insert new List<Technician__c>{ techNortheast1, techNortheast2, techMidwest, techWest };

// 3. Warranties — one Active (far future), one Expiring Soon (within batch's 30-day window), one already Expired
Warranty__c warrantyActive = new Warranty__c(
    Product__c = dishwasher.Id,
    Coverage_Start_Date__c = Date.today().addMonths(-6),
    Coverage_End_Date__c = Date.today().addYears(1),
    Status__c = 'Active',
    Terms__c = 'Standard 2-year parts and labor warranty.'
);
Warranty__c warrantyExpiringSoon = new Warranty__c(
    Product__c = compressor.Id,
    Coverage_Start_Date__c = Date.today().addYears(-2),
    Coverage_End_Date__c = Date.today().addDays(15),
    Status__c = 'Active',
    Terms__c = 'Extended 2-year commercial equipment warranty.'
);
Warranty__c warrantyExpired = new Warranty__c(
    Product__c = lathe.Id,
    Coverage_Start_Date__c = Date.today().addYears(-3),
    Coverage_End_Date__c = Date.today().addDays(-30),
    Status__c = 'Active',
    Terms__c = '3-year limited machinery warranty.'
);
insert new List<Warranty__c>{ warrantyActive, warrantyExpiringSoon, warrantyExpired };

// 4. Claims — mix of statuses, both record types, and technician assignments
//    (assigning a Technician here exercises ClaimTriggerHandler's case-load sync)
Map<String, Schema.RecordTypeInfo> claimRecordTypes = Schema.SObjectType.Claim__c.getRecordTypeInfosByDeveloperName();
Id standardRT = claimRecordTypes.get('Standard').getRecordTypeId();
Id expeditedRT = claimRecordTypes.get('Expedited').getRecordTypeId();

Claim__c claimNew = new Claim__c(
    RecordTypeId = standardRT,
    Warranty__c = warrantyActive.Id,
    Region__c = 'Northeast',
    Status__c = 'New',
    Description__c = 'Dishwasher not draining properly after cycle.',
    Date_Opened__c = Date.today()
);
Claim__c claimAssigned = new Claim__c(
    RecordTypeId = standardRT,
    Warranty__c = warrantyActive.Id,
    Technician__c = techNortheast1.Id,
    Region__c = 'Northeast',
    Status__c = 'Assigned',
    Description__c = 'Leaking from door seal, technician dispatched.',
    Date_Opened__c = Date.today().addDays(-2)
);
Claim__c claimExpedited = new Claim__c(
    RecordTypeId = expeditedRT,
    Warranty__c = warrantyExpiringSoon.Id,
    Technician__c = techMidwest.Id,
    Region__c = 'Midwest',
    Status__c = 'In Progress',
    Claim_Amount__c = 1850.00,
    Description__c = 'Compressor pressure valve failure, production line down.',
    Date_Opened__c = Date.today().addDays(-1)
);
Claim__c claimPendingApproval = new Claim__c(
    RecordTypeId = standardRT,
    Warranty__c = warrantyExpired.Id,
    Technician__c = techWest.Id,
    Region__c = 'West',
    Status__c = 'Pending Approval',
    Claim_Amount__c = 6200.00,
    Description__c = 'Spindle motor replacement, high-value claim requiring manager approval.',
    Date_Opened__c = Date.today().addDays(-5)
);
Claim__c claimResolved = new Claim__c(
    RecordTypeId = standardRT,
    Warranty__c = warrantyActive.Id,
    Technician__c = techNortheast2.Id,
    Region__c = 'Northeast',
    Status__c = 'Resolved',
    Claim_Amount__c = 320.00,
    Description__c = 'Replaced faulty drain pump, resolved on first visit.',
    Date_Opened__c = Date.today().addDays(-10)
);
insert new List<Claim__c>{ claimNew, claimAssigned, claimExpedited, claimPendingApproval, claimResolved };

// 5. Claim Line Items on the two claims with real cost detail
insert new List<Claim_Line_Item__c>{
    new Claim_Line_Item__c(
        Claim__c = claimExpedited.Id, Type__c = 'Part',
        Description__c = 'Replacement pressure relief valve', Quantity__c = 1, Unit_Cost__c = 1200.00
    ),
    new Claim_Line_Item__c(
        Claim__c = claimExpedited.Id, Type__c = 'Labor',
        Description__c = 'Emergency on-site repair', Quantity__c = 4, Unit_Cost__c = 162.50
    ),
    new Claim_Line_Item__c(
        Claim__c = claimPendingApproval.Id, Type__c = 'Part',
        Description__c = 'CNC spindle motor assembly', Quantity__c = 1, Unit_Cost__c = 5400.00
    ),
    new Claim_Line_Item__c(
        Claim__c = claimPendingApproval.Id, Type__c = 'Labor',
        Description__c = 'Motor swap and recalibration', Quantity__c = 8, Unit_Cost__c = 100.00
    )
};

System.debug('--- Seed complete ---');
System.debug('Products: ' + [SELECT COUNT() FROM Product__c]);
System.debug('Warranties: ' + [SELECT COUNT() FROM Warranty__c]);
System.debug('Technicians: ' + [SELECT COUNT() FROM Technician__c]);
System.debug('Claims: ' + [SELECT COUNT() FROM Claim__c]);
System.debug('Claim Line Items: ' + [SELECT COUNT() FROM Claim_Line_Item__c]);
