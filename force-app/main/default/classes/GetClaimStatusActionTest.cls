@isTest
private class GetClaimStatusActionTest {
  @TestSetup
  static void setup() {
    Product__c product = new Product__c(
      Name = 'Test Product',
      Model_Number__c = 'M1',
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

    Technician__c tech = new Technician__c(
      Name = 'Test Tech',
      Region__c = 'Northeast'
    );
    insert tech;

    insert new Claim__c(
      Warranty__c = warranty.Id,
      Technician__c = tech.Id,
      Status__c = 'In Progress',
      Region__c = 'Northeast',
      Claim_Amount__c = 250,
      Description__c = 'Test claim for agent lookup',
      Date_Opened__c = Date.today()
    );
  }

  @isTest
  static void testGetStatusReturnsClaimDetails() {
    Claim__c claim = [SELECT Name FROM Claim__c LIMIT 1];

    GetClaimStatusAction.Request req = new GetClaimStatusAction.Request();
    req.claimNumber = claim.Name;

    Test.startTest();
    List<GetClaimStatusAction.Response> responses = GetClaimStatusAction.getStatus(
      new List<GetClaimStatusAction.Request>{ req }
    );
    Test.stopTest();

    System.assertEquals(1, responses.size());
    GetClaimStatusAction.Response res = responses[0];
    System.assertEquals(true, res.found);
    System.assertEquals('In Progress', res.status);
    System.assertEquals('Northeast', res.region);
    System.assertEquals('Test Tech', res.technicianName);
    System.assertEquals('Test Product', res.productName);
    System.assertEquals(250, res.claimAmount);
  }

  @isTest
  static void testGetStatusHandlesUnknownClaimNumber() {
    GetClaimStatusAction.Request req = new GetClaimStatusAction.Request();
    req.claimNumber = 'CLM-9999';

    Test.startTest();
    List<GetClaimStatusAction.Response> responses = GetClaimStatusAction.getStatus(
      new List<GetClaimStatusAction.Request>{ req }
    );
    Test.stopTest();

    GetClaimStatusAction.Response res = responses[0];
    System.assertEquals(false, res.found);
    System.assert(res.message.contains('No claim found'));
  }
}
