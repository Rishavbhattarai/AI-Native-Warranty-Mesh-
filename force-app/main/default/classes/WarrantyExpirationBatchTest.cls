@isTest
private class WarrantyExpirationBatchTest {
  @TestSetup
  static void setup() {
    Product__c product = new Product__c(
      Name = 'Test Product',
      Model_Number__c = 'M1',
      Category__c = 'Appliance'
    );
    insert product;

    insert new List<Warranty__c>{
      new Warranty__c(
        Product__c = product.Id,
        Coverage_Start_Date__c = Date.today().addYears(-2),
        Coverage_End_Date__c = Date.today().addDays(-5),
        Status__c = 'Active'
      ),
      new Warranty__c(
        Product__c = product.Id,
        Coverage_Start_Date__c = Date.today().addYears(-1),
        Coverage_End_Date__c = Date.today().addDays(10),
        Status__c = 'Active'
      ),
      new Warranty__c(
        Product__c = product.Id,
        Coverage_Start_Date__c = Date.today(),
        Coverage_End_Date__c = Date.today().addYears(1),
        Status__c = 'Active'
      )
    };
  }

  @isTest
  static void testBatchUpdatesStatusesAndChainsNotification() {
    Test.startTest();
    Database.executeBatch(new WarrantyExpirationBatch(), 200);
    Test.stopTest();

    Map<Date, Warranty__c> byEndDate = new Map<Date, Warranty__c>();
    for (Warranty__c warranty : [
      SELECT Coverage_End_Date__c, Status__c, Last_Notified_Date__c
      FROM Warranty__c
    ]) {
      byEndDate.put(warranty.Coverage_End_Date__c, warranty);
    }

    Warranty__c pastDue = byEndDate.get(Date.today().addDays(-5));
    System.assertEquals(
      'Expired',
      pastDue.Status__c,
      'Past-due warranty should be Expired'
    );
    System.assertNotEquals(
      null,
      pastDue.Last_Notified_Date__c,
      'Expired warranty should be notified'
    );

    Warranty__c nearTerm = byEndDate.get(Date.today().addDays(10));
    System.assertEquals(
      'Expiring Soon',
      nearTerm.Status__c,
      'Near-term warranty should be Expiring Soon'
    );
    System.assertNotEquals(
      null,
      nearTerm.Last_Notified_Date__c,
      'Expiring warranty should be notified'
    );

    Warranty__c farFuture = byEndDate.get(Date.today().addYears(1));
    System.assertEquals(
      'Active',
      farFuture.Status__c,
      'Far-future warranty should remain Active'
    );
    System.assertEquals(
      null,
      farFuture.Last_Notified_Date__c,
      'Untouched warranty should not be notified'
    );
  }
}
