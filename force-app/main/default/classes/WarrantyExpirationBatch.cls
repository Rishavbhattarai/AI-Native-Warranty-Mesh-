public class WarrantyExpirationBatch implements Database.Batchable<SObject>, Database.Stateful {
  private static final Integer EXPIRING_SOON_WINDOW_DAYS = 30;

  private Set<Id> updatedWarrantyIds = new Set<Id>();

  public Database.QueryLocator start(Database.BatchableContext bc) {
    return Database.getQueryLocator(
      [
        SELECT Id, Status__c, Coverage_End_Date__c
        FROM Warranty__c
        WHERE
          Status__c IN ('Active', 'Expiring Soon')
          AND Coverage_End_Date__c <= :Date.today()
            .addDays(EXPIRING_SOON_WINDOW_DAYS)
      ]
    );
  }

  public void execute(Database.BatchableContext bc, List<Warranty__c> scope) {
    List<Warranty__c> toUpdate = new List<Warranty__c>();

    for (Warranty__c warranty : scope) {
      String newStatus = (warranty.Coverage_End_Date__c < Date.today())
        ? 'Expired'
        : 'Expiring Soon';
      if (warranty.Status__c != newStatus) {
        warranty.Status__c = newStatus;
        toUpdate.add(warranty);
      }
    }

    if (toUpdate.isEmpty()) {
      return;
    }

    try {
      update toUpdate;
      for (Warranty__c warranty : toUpdate) {
        updatedWarrantyIds.add(warranty.Id);
      }
    } catch (Exception ex) {
      ErrorLogger.log('WarrantyExpirationBatch', 'execute', ex);
    }
  }

  public void finish(Database.BatchableContext bc) {
    if (!updatedWarrantyIds.isEmpty()) {
      System.enqueueJob(new WarrantyNotificationQueueable(updatedWarrantyIds));
    }
  }
}
