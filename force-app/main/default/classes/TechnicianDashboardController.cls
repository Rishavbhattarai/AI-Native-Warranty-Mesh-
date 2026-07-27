public with sharing class TechnicianDashboardController {
  @AuraEnabled(cacheable=true)
  public static List<Technician__c> getTechnicians() {
    return [SELECT Id, Name FROM Technician__c ORDER BY Name];
  }

  @AuraEnabled(cacheable=true)
  public static List<Claim__c> getClaims(Id technicianId) {
    String query =
      'SELECT Id, Name, Status__c, Region__c, Claim_Amount__c, Date_Opened__c, ' +
      'Technician__c, Technician__r.Name, Warranty__r.Product__r.Name ' +
      'FROM Claim__c WHERE Technician__c != null';
    if (technicianId != null) {
      query += ' AND Technician__c = :technicianId';
    }
    query += ' ORDER BY Date_Opened__c DESC';
    return Database.query(query);
  }

  @AuraEnabled
  public static void saveClaimUpdates(List<Claim__c> updates) {
    try {
      update updates;
    } catch (Exception ex) {
      ErrorLogger.log('TechnicianDashboardController', 'saveClaimUpdates', ex);
      AuraHandledException aex = new AuraHandledException(ex.getMessage());
      aex.setMessage(ex.getMessage());
      throw aex;
    }
  }
}
