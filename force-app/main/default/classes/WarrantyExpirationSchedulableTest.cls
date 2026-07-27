@isTest
private class WarrantyExpirationSchedulableTest {
  @isTest
  static void testExecuteLaunchesBatch() {
    Product__c product = new Product__c(
      Name = 'Test Product',
      Model_Number__c = 'M1',
      Category__c = 'Appliance'
    );
    insert product;

    insert new Warranty__c(
      Product__c = product.Id,
      Coverage_Start_Date__c = Date.today().addYears(-2),
      Coverage_End_Date__c = Date.today().addDays(-1),
      Status__c = 'Active'
    );

    Test.startTest();
    new WarrantyExpirationSchedulable().execute(null);
    Test.stopTest();

    Warranty__c updated = [SELECT Status__c FROM Warranty__c LIMIT 1];
    System.assertEquals(
      'Expired',
      updated.Status__c,
      'Executing the schedulable should run the batch and expire the warranty'
    );
  }

  @isTest
  static void testJobCanBeScheduled() {
    Test.startTest();
    String jobId = System.schedule(
      'Warranty Expiration Job Test',
      '0 0 1 * * ?',
      new WarrantyExpirationSchedulable()
    );
    Test.stopTest();

    CronTrigger job = [
      SELECT CronExpression, State
      FROM CronTrigger
      WHERE Id = :jobId
    ];
    System.assertEquals(
      '0 0 1 * * ?',
      job.CronExpression,
      'Job should be scheduled with the expected cron expression'
    );
  }
}
