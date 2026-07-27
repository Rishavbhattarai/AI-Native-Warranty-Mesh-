@isTest
private class ClaimSubmissionControllerTest {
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
  static void testGetWarrantyOptionsReturnsActiveWarranties() {
    Test.startTest();
    List<ClaimSubmissionController.WarrantyOption> options = ClaimSubmissionController.getWarrantyOptions();
    Test.stopTest();

    System.assertEquals(1, options.size());
    System.assert(options[0].label.contains('Test Product'));
  }

  @isTest
  static void testSubmitClaimWithLineItemsSucceeds() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    ClaimSubmissionController.ClaimWizardInput input = new ClaimSubmissionController.ClaimWizardInput();
    input.warrantyId = warranty.Id;
    input.region = 'Northeast';
    input.description = 'Test claim from wizard';
    input.claimAmount = 500;
    input.recordTypeName = 'Standard';

    ClaimSubmissionController.LineItemInput line1 = new ClaimSubmissionController.LineItemInput();
    line1.type = 'Part';
    line1.description = 'Widget';
    line1.quantity = 2;
    line1.unitCost = 50;
    input.lineItems = new List<ClaimSubmissionController.LineItemInput>{
      line1
    };

    Test.startTest();
    ClaimSubmissionController.ClaimResult result = ClaimSubmissionController.submitClaim(
      JSON.serialize(input)
    );
    Test.stopTest();

    System.assertNotEquals(null, result.claimId);
    System.assertNotEquals(null, result.claimNumber);

    List<Claim_Line_Item__c> items = [
      SELECT Id, Type__c, Quantity__c
      FROM Claim_Line_Item__c
      WHERE Claim__c = :result.claimId
    ];
    System.assertEquals(1, items.size());
    System.assertEquals('Part', items[0].Type__c);
  }

  @isTest
  static void testSubmitClaimWithoutLineItemsSucceeds() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    ClaimSubmissionController.ClaimWizardInput input = new ClaimSubmissionController.ClaimWizardInput();
    input.warrantyId = warranty.Id;
    input.region = 'Southeast';

    Test.startTest();
    ClaimSubmissionController.ClaimResult result = ClaimSubmissionController.submitClaim(
      JSON.serialize(input)
    );
    Test.stopTest();

    System.assertNotEquals(null, result.claimId);
    List<Claim_Line_Item__c> items = [
      SELECT Id
      FROM Claim_Line_Item__c
      WHERE Claim__c = :result.claimId
    ];
    System.assertEquals(0, items.size());
  }

  @isTest
  static void testSubmitClaimInvalidInputThrowsAuraHandledException() {
    ClaimSubmissionController.ClaimWizardInput input = new ClaimSubmissionController.ClaimWizardInput();
    input.region = 'Northeast';
    // warrantyId intentionally omitted

    Boolean threw = false;
    Test.startTest();
    try {
      ClaimSubmissionController.submitClaim(JSON.serialize(input));
    } catch (AuraHandledException ex) {
      threw = true;
    }
    Test.stopTest();

    System.assert(threw, 'Expected an AuraHandledException for invalid input');
  }

  @isTest
  static void testSubmitClaimRollsBackOnLineItemFailure() {
    Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

    ClaimSubmissionController.ClaimWizardInput input = new ClaimSubmissionController.ClaimWizardInput();
    input.warrantyId = warranty.Id;
    input.region = 'Northeast';

    ClaimSubmissionController.LineItemInput badLine = new ClaimSubmissionController.LineItemInput();
    // Type__c is required on Claim_Line_Item__c and intentionally left blank here
    badLine.description = 'Bad line';
    badLine.quantity = 1;
    badLine.unitCost = 10;
    input.lineItems = new List<ClaimSubmissionController.LineItemInput>{
      badLine
    };

    Integer claimsBefore = [SELECT COUNT() FROM Claim__c];

    Boolean threw = false;
    Test.startTest();
    try {
      ClaimSubmissionController.submitClaim(JSON.serialize(input));
    } catch (AuraHandledException ex) {
      threw = true;
    }
    Test.stopTest();

    System.assert(
      threw,
      'Expected an AuraHandledException when line item insert fails'
    );
    Integer claimsAfter = [SELECT COUNT() FROM Claim__c];
    System.assertEquals(
      claimsBefore,
      claimsAfter,
      'Claim insert should have rolled back with the failed line item'
    );
  }
}
