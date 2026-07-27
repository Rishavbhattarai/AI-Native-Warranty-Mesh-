trigger ClaimEscalatedTrigger on Claim_Escalated__e(after insert) {
  List<Error_Log__c> logs = new List<Error_Log__c>();

  for (Claim_Escalated__e event : Trigger.new) {
    logs.add(
      new Error_Log__c(
        Apex_Class__c = 'ClaimEscalatedTrigger',
        Apex_Method__c = 'afterInsert',
        Error_Message__c = 'Claim ' +
          event.Claim_Number__c +
          ' was escalated in region ' +
          event.Region__c +
          '.',
        Log_Level__c = 'Info',
        Related_Record_Id__c = event.Claim_Id__c,
        Occurred_At__c = System.now()
      )
    );
  }

  if (!logs.isEmpty()) {
    insert logs;
  }
}
