@isTest
private class CreateWarrantyClaimActionTest {
  @TestSetup
  static void setup() {
    Product__c product = new Product__c(
      Name = 'Test Product',
      Model_Number__c = 'M1',
      Category__c = 'Appliance'
    );
    insert product;

    insert new Warranty__c(
      Product__c = product.Id,
      Coverage_Start_Date__c = Date.today().addYears(-1),
      Coverage_End_Date__c = Date.today().addYears(1),
      Status__c = 'Active'
    );
  }

  @isTest
  static void testCreateClaimByWarrantyId() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    CreateWarrantyClaimAction.Request req = new CreateWarrantyClaimAction.Request();
    req.warrantyIdentifier = warranty.Id;
    req.region = 'Northeast';
    req.description = 'Created via agent action';
    req.claimAmount = 300;

    Test.startTest();
    List<CreateWarrantyClaimAction.Response> responses = CreateWarrantyClaimAction.createClaim(
      new List<CreateWarrantyClaimAction.Request>{ req }
    );
    Test.stopTest();

    CreateWarrantyClaimAction.Response res = responses[0];
    System.assertEquals(true, res.success);
    System.assertNotEquals(null, res.claimNumber);

    Claim__c created = [
      SELECT Region__c, Claim_Amount__c
      FROM Claim__c
      WHERE Name = :res.claimNumber
    ];
    System.assertEquals('Northeast', created.Region__c);
    System.assertEquals(300, created.Claim_Amount__c);
  }

  @isTest
  static void testCreateClaimByWarrantyNumber() {
    Warranty__c warranty = [SELECT Name FROM Warranty__c LIMIT 1];

    CreateWarrantyClaimAction.Request req = new CreateWarrantyClaimAction.Request();
    req.warrantyIdentifier = warranty.Name;
    req.region = 'Midwest';

    Test.startTest();
    List<CreateWarrantyClaimAction.Response> responses = CreateWarrantyClaimAction.createClaim(
      new List<CreateWarrantyClaimAction.Request>{ req }
    );
    Test.stopTest();

    System.assertEquals(true, responses[0].success);
  }

  @isTest
  static void testCreateClaimUnknownWarrantyReturnsFailureMessage() {
    CreateWarrantyClaimAction.Request req = new CreateWarrantyClaimAction.Request();
    req.warrantyIdentifier = 'WAR-9999';
    req.region = 'West';

    Test.startTest();
    List<CreateWarrantyClaimAction.Response> responses = CreateWarrantyClaimAction.createClaim(
      new List<CreateWarrantyClaimAction.Request>{ req }
    );
    Test.stopTest();

    CreateWarrantyClaimAction.Response res = responses[0];
    System.assertEquals(false, res.success);
    System.assert(res.message.contains('No warranty found'));
  }

  @isTest
  static void testCreateClaimMissingRegionReturnsFailureMessage() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    CreateWarrantyClaimAction.Request req = new CreateWarrantyClaimAction.Request();
    req.warrantyIdentifier = warranty.Id;
    // region intentionally omitted

    Test.startTest();
    List<CreateWarrantyClaimAction.Response> responses = CreateWarrantyClaimAction.createClaim(
      new List<CreateWarrantyClaimAction.Request>{ req }
    );
    Test.stopTest();

    System.assertEquals(false, responses[0].success);
  }
}
