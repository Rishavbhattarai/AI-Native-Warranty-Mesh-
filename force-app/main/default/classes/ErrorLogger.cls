public with sharing class ErrorLogger {
  public static void log(String apexClass, String apexMethod, Exception ex) {
    log(apexClass, apexMethod, ex, null);
  }

  public static void log(
    String apexClass,
    String apexMethod,
    Exception ex,
    Id relatedRecordId
  ) {
    try {
      insert new Error_Log__c(
        Apex_Class__c = apexClass,
        Apex_Method__c = apexMethod,
        Error_Message__c = ex.getMessage(),
        Stack_Trace__c = ex.getStackTraceString(),
        Related_Record_Id__c = relatedRecordId,
        Log_Level__c = 'Error',
        Occurred_At__c = System.now()
      );
    } catch (Exception loggingFailure) {
      // Never let logging itself break the caller's transaction.
      System.debug(
        LoggingLevel.ERROR,
        'ErrorLogger failed to persist log for ' +
          apexClass +
          '.' +
          apexMethod +
          ' | original error: ' +
          ex.getMessage() +
          ' | logging error: ' +
          loggingFailure.getMessage()
      );
    }
  }
}
