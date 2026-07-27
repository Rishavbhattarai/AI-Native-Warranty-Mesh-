public class WarrantyNotificationQueueable implements Queueable {
  private Set<Id> warrantyIds;

  public WarrantyNotificationQueueable(Set<Id> warrantyIds) {
    this.warrantyIds = warrantyIds;
  }

  public void execute(QueueableContext context) {
    if (warrantyIds == null || warrantyIds.isEmpty()) {
      return;
    }

    List<Warranty__c> warranties = [
      SELECT Id
      FROM Warranty__c
      WHERE Id IN :warrantyIds
    ];

    try {
      for (Warranty__c warranty : warranties) {
        warranty.Last_Notified_Date__c = Date.today();
      }
      update warranties;
    } catch (Exception ex) {
      ErrorLogger.log('WarrantyNotificationQueueable', 'execute', ex);
    }
  }
}
