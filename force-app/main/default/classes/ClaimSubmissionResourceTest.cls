@isTest
private class ClaimSubmissionResourceTest {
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

    insert new Technician__c(Name = 'Test Tech', Region__c = 'Northeast');
  }

  private static RestRequest buildRequest(Map<String, Object> payload) {
    RestRequest req = new RestRequest();
    req.requestUri = '/services/apexrest/v1/claims';
    req.httpMethod = 'POST';
    req.requestBody = Blob.valueOf(JSON.serialize(payload));
    return req;
  }

  @isTest
  static void testSubmitClaimSuccessDefaultsToStandard() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];
    Technician__c tech = [SELECT Id FROM Technician__c LIMIT 1];

    RestContext.request = buildRequest(
      new Map<String, Object>{
        'warrantyId' => warranty.Id,
        'technicianId' => tech.Id,
        'region' => 'Northeast',
        'description' => 'Dishwasher not draining',
        'claimAmount' => 250.00
      }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(true, response.success);
    System.assertNotEquals(null, response.claimId);
    System.assertEquals(201, RestContext.response.statusCode);

    Claim__c claim = [
      SELECT
        Warranty__c,
        Technician__c,
        Region__c,
        Status__c,
        RecordType.DeveloperName
      FROM Claim__c
      WHERE Id = :response.claimId
    ];
    System.assertEquals(warranty.Id, claim.Warranty__c);
    System.assertEquals(tech.Id, claim.Technician__c);
    System.assertEquals('Northeast', claim.Region__c);
    System.assertEquals('New', claim.Status__c);
    System.assertEquals('Standard', claim.RecordType.DeveloperName);
  }

  @isTest
  static void testSubmitClaimHonorsExplicitRecordType() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    RestContext.request = buildRequest(
      new Map<String, Object>{
        'warrantyId' => warranty.Id,
        'region' => 'Midwest',
        'recordTypeName' => 'Expedited'
      }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(true, response.success);
    Claim__c claim = [
      SELECT RecordType.DeveloperName
      FROM Claim__c
      WHERE Id = :response.claimId
    ];
    System.assertEquals('Expedited', claim.RecordType.DeveloperName);
  }

  @isTest
  static void testSubmitClaimMissingRegionReturns400() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    RestContext.request = buildRequest(
      new Map<String, Object>{ 'warrantyId' => warranty.Id }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(false, response.success);
    System.assertEquals(400, RestContext.response.statusCode);
  }

  @isTest
  static void testSubmitClaimMalformedWarrantyIdReturns400() {
    RestContext.request = buildRequest(
      new Map<String, Object>{
        'warrantyId' => 'not-a-real-id',
        'region' => 'Northeast'
      }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(false, response.success);
    System.assertEquals(400, RestContext.response.statusCode);
  }

  @isTest
  static void testSubmitClaimWarrantyNotFoundReturns400() {
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];
    Warranty__c deleted = new Warranty__c(
      Product__c = product.Id,
      Coverage_Start_Date__c = Date.today().addYears(-1),
      Coverage_End_Date__c = Date.today().addYears(1),
      Status__c = 'Active'
    );
    insert deleted;
    delete deleted;

    RestContext.request = buildRequest(
      new Map<String, Object>{
        'warrantyId' => deleted.Id,
        'region' => 'Northeast'
      }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(false, response.success);
    System.assertEquals(400, RestContext.response.statusCode);
  }

  @isTest
  static void testSubmitClaimInvalidTechnicianIdReturns400() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    RestContext.request = buildRequest(
      new Map<String, Object>{
        'warrantyId' => warranty.Id,
        'region' => 'Northeast',
        'technicianId' => 'not-a-real-id'
      }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(false, response.success);
    System.assertEquals(400, RestContext.response.statusCode);
  }

  @isTest
  static void testSubmitClaimUnknownRecordTypeReturns400() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    RestContext.request = buildRequest(
      new Map<String, Object>{
        'warrantyId' => warranty.Id,
        'region' => 'Northeast',
        'recordTypeName' => 'Bogus'
      }
    );
    RestContext.response = new RestResponse();

    Test.startTest();
    ClaimSubmissionResource.ClaimSubmissionResponse response = ClaimSubmissionResource.submitClaim();
    Test.stopTest();

    System.assertEquals(false, response.success);
    System.assertEquals(400, RestContext.response.statusCode);
  }
}
