public class ClaimTriggerHandler extends TriggerHandler {
  private static final Set<String> OPEN_STATUSES = new Set<String>{
    'New',
    'Assigned',
    'In Progress',
    'Escalated',
    'Pending Approval',
    'Approved'
  };

  protected override void afterInsert() {
    syncTechnicianCaseLoad(null, (List<Claim__c>) Trigger.new);
  }

  protected override void afterUpdate() {
    syncTechnicianCaseLoad(
      (Map<Id, Claim__c>) Trigger.oldMap,
      (List<Claim__c>) Trigger.new
    );
    publishEscalationEvents(
      (Map<Id, Claim__c>) Trigger.oldMap,
      (List<Claim__c>) Trigger.new
    );
  }

  protected override void afterDelete() {
    syncTechnicianCaseLoad((Map<Id, Claim__c>) Trigger.oldMap, null);
  }

  protected override void afterUndelete() {
    syncTechnicianCaseLoad(null, (List<Claim__c>) Trigger.new);
  }

  private void syncTechnicianCaseLoad(
    Map<Id, Claim__c> oldMap,
    List<Claim__c> newRecords
  ) {
    Map<Id, Integer> deltaByTechnician = new Map<Id, Integer>();

    if (newRecords != null) {
      for (Claim__c claim : newRecords) {
        Claim__c oldClaim = (oldMap != null) ? oldMap.get(claim.Id) : null;
        applyDelta(deltaByTechnician, oldClaim, claim);
      }
    } else if (oldMap != null) {
      for (Claim__c claim : oldMap.values()) {
        applyDelta(deltaByTechnician, claim, null);
      }
    }

    if (deltaByTechnician.isEmpty()) {
      return;
    }

    List<Technician__c> technicians = [
      SELECT Id, Active_Case_Load__c
      FROM Technician__c
      WHERE Id IN :deltaByTechnician.keySet()
    ];

    for (Technician__c tech : technicians) {
      Integer currentLoad = (tech.Active_Case_Load__c == null)
        ? 0
        : (Integer) tech.Active_Case_Load__c;
      tech.Active_Case_Load__c = Math.max(
        0,
        currentLoad + deltaByTechnician.get(tech.Id)
      );
    }

    if (!technicians.isEmpty()) {
      update technicians;
    }
  }

  private void applyDelta(
    Map<Id, Integer> deltaByTechnician,
    Claim__c oldClaim,
    Claim__c newClaim
  ) {
    Boolean wasOpen =
      oldClaim != null &&
      oldClaim.Technician__c != null &&
      OPEN_STATUSES.contains(oldClaim.Status__c);
    Boolean isOpen =
      newClaim != null &&
      newClaim.Technician__c != null &&
      OPEN_STATUSES.contains(newClaim.Status__c);

    if (
      wasOpen && !(isOpen && newClaim.Technician__c == oldClaim.Technician__c)
    ) {
      increment(deltaByTechnician, oldClaim.Technician__c, -1);
    }
    if (
      isOpen && !(wasOpen && oldClaim.Technician__c == newClaim.Technician__c)
    ) {
      increment(deltaByTechnician, newClaim.Technician__c, 1);
    }
  }

  private void increment(
    Map<Id, Integer> deltaByTechnician,
    Id technicianId,
    Integer amount
  ) {
    Integer current = deltaByTechnician.containsKey(technicianId)
      ? deltaByTechnician.get(technicianId)
      : 0;
    deltaByTechnician.put(technicianId, current + amount);
  }

  private void publishEscalationEvents(
    Map<Id, Claim__c> oldMap,
    List<Claim__c> newRecords
  ) {
    List<Claim_Escalated__e> eventsToPublish = new List<Claim_Escalated__e>();

    for (Claim__c claim : newRecords) {
      Claim__c oldClaim = oldMap.get(claim.Id);
      Boolean justEscalated =
        claim.Status__c == 'Escalated' &&
        oldClaim.Status__c != 'Escalated';
      if (justEscalated) {
        eventsToPublish.add(
          new Claim_Escalated__e(
            Claim_Id__c = claim.Id,
            Claim_Number__c = claim.Name,
            Region__c = claim.Region__c,
            Escalated_Date__c = System.now()
          )
        );
      }
    }

    if (!eventsToPublish.isEmpty()) {
      EventBus.publish(eventsToPublish);
    }
  }
}
