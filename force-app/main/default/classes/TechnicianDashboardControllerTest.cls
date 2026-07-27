@isTest
private class TechnicianDashboardControllerTest {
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

    insert new List<Technician__c>{
      new Technician__c(Name = 'Tech One', Region__c = 'Northeast'),
      new Technician__c(Name = 'Tech Two', Region__c = 'Midwest')
    };

    Technician__c tech1 = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
    ];
    Technician__c tech2 = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech Two'
    ];

    insert new List<Claim__c>{
      new Claim__c(
        Warranty__c = warranty.Id,
        Technician__c = tech1.Id,
        Status__c = 'New',
        Region__c = 'Northeast',
        Date_Opened__c = Date.today()
      ),
      new Claim__c(
        Warranty__c = warranty.Id,
        Technician__c = tech2.Id,
        Status__c = 'Assigned',
        Region__c = 'Midwest',
        Date_Opened__c = Date.today()
      )
    };
  }

  @isTest
  static void testGetTechniciansReturnsAllOrderedByName() {
    Test.startTest();
    List<Technician__c> technicians = TechnicianDashboardController.getTechnicians();
    Test.stopTest();

    System.assertEquals(2, technicians.size());
    System.assertEquals('Tech One', technicians[0].Name);
    System.assertEquals('Tech Two', technicians[1].Name);
  }

  @isTest
  static void testGetClaimsWithoutFilterReturnsAllAssignedClaims() {
    Test.startTest();
    List<Claim__c> claims = TechnicianDashboardController.getClaims(null);
    Test.stopTest();

    System.assertEquals(2, claims.size());
  }

  @isTest
  static void testGetClaimsFiltersByTechnician() {
    Technician__c tech1 = [
      SELECT Id
      FROM Technician__c
      WHERE Name = 'Tech One'
    ];

    Test.startTest();
    List<Claim__c> claims = TechnicianDashboardController.getClaims(tech1.Id);
    Test.stopTest();

    System.assertEquals(1, claims.size());
    System.assertEquals(tech1.Id, claims[0].Technician__c);
  }

  @isTest
  static void testSaveClaimUpdatesAppliesChanges() {
    Claim__c claim = [SELECT Id FROM Claim__c WHERE Status__c = 'New' LIMIT 1];
    Claim__c claimEdit = new Claim__c(
      Id = claim.Id,
      Status__c = 'In Progress',
      Claim_Amount__c = 199.99
    );

    Test.startTest();
    TechnicianDashboardController.saveClaimUpdates(
      new List<Claim__c>{ claimEdit }
    );
    Test.stopTest();

    Claim__c updated = [
      SELECT Status__c, Claim_Amount__c
      FROM Claim__c
      WHERE Id = :claim.Id
    ];
    System.assertEquals('In Progress', updated.Status__c);
    System.assertEquals(199.99, updated.Claim_Amount__c);
  }

  @isTest
  static void testSaveClaimUpdatesRejectsInvalidStatus() {
    Claim__c claim = [SELECT Id FROM Claim__c WHERE Status__c = 'New' LIMIT 1];
    Claim__c claimEdit = new Claim__c(
      Id = claim.Id,
      Status__c = 'Not A Real Status'
    );

    Boolean threw = false;
    Test.startTest();
    try {
      TechnicianDashboardController.saveClaimUpdates(
        new List<Claim__c>{ claimEdit }
      );
    } catch (AuraHandledException ex) {
      threw = true;
    }
    Test.stopTest();

    System.assert(
      threw,
      'Expected an AuraHandledException for an invalid restricted picklist value'
    );
    Claim__c unchanged = [SELECT Status__c FROM Claim__c WHERE Id = :claim.Id];
    System.assertEquals(
      'New',
      unchanged.Status__c,
      'Status should remain unchanged after a rejected save'
    );
  }
}
