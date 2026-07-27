@isTest
private class ClaimTriggerHandlerTest {
  @TestSetup
  static void setup() {
    Product__c product = new Product__c(
      Name = 'Test Dishwasher',
      Model_Number__c = 'DW-100',
      Category__c = 'Appliance'
    );
    insert product;

    Warranty__c warranty = new Warranty__c(
      Product__c = product.Id,
      Coverage_Start_Date__c = Date.today().addYears(-1),
      Coverage_End_Date__c = Date.today().addYears(1),
      Status__c = 'Active'
    );
    insert warranty;

    insert new List<Technician__c>{
      new Technician__c(Name = 'Tech One', Region__c = 'Northeast'),
      new Technician__c(Name = 'Tech Two', Region__c = 'Northeast')
    };
  }

  private static Claim__c buildClaim(Id warrantyId, Id technicianId) {
    return new Claim__c(
      Warranty__c = warrantyId,
      Technician__c = technicianId,
      Status__c = 'New',
      Region__c = 'Northeast',
      Date_Opened__c = Date.today()
    );
  }

  @isTest
  static void testCaseLoadIncrementsOnInsert() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];

    Test.startTest();
    insert buildClaim(warranty.Id, tech.Id);
    Test.stopTest();

    Technician__c updated = [
      SELECT Active_Case_Load__c
      FROM Technician__c
      WHERE Id = :tech.Id
    ];
    System.assertEquals(
      1,
      updated.Active_Case_Load__c,
      'Case load should increment when an open claim is assigned'
    );
  }

  @isTest
  static void testCaseLoadDecrementsWhenClaimClosed() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];

    Claim__c claim = buildClaim(warranty.Id, tech.Id);
    insert claim;

    Test.startTest();
    claim.Status__c = 'Closed';
    update claim;
    Test.stopTest();

    Technician__c updated = [
      SELECT Active_Case_Load__c
      FROM Technician__c
      WHERE Id = :tech.Id
    ];
    System.assertEquals(
      0,
      updated.Active_Case_Load__c,
      'Case load should decrement when claim is closed'
    );
  }

  @isTest
  static void testCaseLoadMovesOnReassignment() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech1 = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];
    Technician__c tech2 = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech Two'
      LIMIT 1
    ];

    Claim__c claim = buildClaim(warranty.Id, tech1.Id);
    insert claim;

    Test.startTest();
    claim.Technician__c = tech2.Id;
    update claim;
    Test.stopTest();

    Map<Id, Technician__c> techs = new Map<Id, Technician__c>(
      [
        SELECT Active_Case_Load__c
        FROM Technician__c
        WHERE Id IN (:tech1.Id, :tech2.Id)
      ]
    );
    System.assertEquals(
      0,
      techs.get(tech1.Id).Active_Case_Load__c,
      'Old technician should be decremented'
    );
    System.assertEquals(
      1,
      techs.get(tech2.Id).Active_Case_Load__c,
      'New technician should be incremented'
    );
  }

  @isTest
  static void testCaseLoadDecrementsOnDelete() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];

    Claim__c claim = buildClaim(warranty.Id, tech.Id);
    insert claim;

    Test.startTest();
    delete claim;
    Test.stopTest();

    Technician__c updated = [
      SELECT Active_Case_Load__c
      FROM Technician__c
      WHERE Id = :tech.Id
    ];
    System.assertEquals(
      0,
      updated.Active_Case_Load__c,
      'Case load should decrement when an open claim is deleted'
    );
  }

  @isTest
  static void testCaseLoadRestoresOnUndelete() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];

    Claim__c claim = buildClaim(warranty.Id, tech.Id);
    insert claim;
    delete claim;

    Test.startTest();
    undelete claim;
    Test.stopTest();

    Technician__c updated = [
      SELECT Active_Case_Load__c
      FROM Technician__c
      WHERE Id = :tech.Id
    ];
    System.assertEquals(
      1,
      updated.Active_Case_Load__c,
      'Case load should restore when an open claim is undeleted'
    );
  }

  @isTest
  static void testEscalationPublishesEventAndSubscriberLogsIt() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];

    Claim__c claim = buildClaim(warranty.Id, tech.Id);
    insert claim;

    Test.startTest();
    claim.Status__c = 'Escalated';
    update claim;
    Test.getEventBus().deliver();
    Test.stopTest();

    List<Error_Log__c> logs = [
      SELECT Error_Message__c, Log_Level__c, Related_Record_Id__c
      FROM Error_Log__c
      WHERE Apex_Class__c = 'ClaimEscalatedTrigger'
    ];
    System.assertEquals(
      1,
      logs.size(),
      'Expected the subscriber trigger to log exactly one escalation event'
    );
    System.assertEquals('Info', logs[0].Log_Level__c);
    System.assertEquals(claim.Id, logs[0].Related_Record_Id__c);
    System.assert(logs[0].Error_Message__c.contains('escalated'));
  }

  @isTest
  static void testNoEscalationEventWhenStatusUnchanged() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
      LIMIT 1
    ];

    Claim__c claim = buildClaim(warranty.Id, tech.Id);
    insert claim;

    Test.startTest();
    claim.Status__c = 'Assigned';
    update claim;
    Test.getEventBus().deliver();
    Test.stopTest();

    Integer logCount = [
      SELECT COUNT()
      FROM Error_Log__c
      WHERE Apex_Class__c = 'ClaimEscalatedTrigger'
    ];
    System.assertEquals(
      0,
      logCount,
      'No escalation event should be published for a non-escalation status change'
    );
  }
}
