@isTest
private class ErrorLoggerTest {
  @isTest
  static void testLogInsertsErrorRecord() {
    Test.startTest();
    try {
      Integer result = 1 / 0;
    } catch (Exception ex) {
      ErrorLogger.log('ErrorLoggerTest', 'testLogInsertsErrorRecord', ex);
    }
    Test.stopTest();

    List<Error_Log__c> logs = [
      SELECT Apex_Class__c, Apex_Method__c, Log_Level__c
      FROM Error_Log__c
    ];
    System.assertEquals(
      1,
      logs.size(),
      'Expected exactly one error log record'
    );
    System.assertEquals('ErrorLoggerTest', logs[0].Apex_Class__c);
    System.assertEquals('Error', logs[0].Log_Level__c);
  }

  @isTest
  static void testLogWithRelatedRecordId() {
    Product__c product = new Product__c(
      Name = 'Test Product',
      Model_Number__c = 'M1',
      Category__c = 'Appliance'
    );
    insert product;

    Test.startTest();
    try {
      Integer result = 1 / 0;
    } catch (Exception ex) {
      ErrorLogger.log(
        'ErrorLoggerTest',
        'testLogWithRelatedRecordId',
        ex,
        product.Id
      );
    }
    Test.stopTest();

    Error_Log__c logRecord = [
      SELECT Related_Record_Id__c
      FROM Error_Log__c
      LIMIT 1
    ];
    System.assertEquals(
      product.Id,
      logRecord.Related_Record_Id__c,
      'Related record id should be captured'
    );
  }
}
