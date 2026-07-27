public with sharing class ClaimService {
  public static Claim__c createClaim(ClaimSubmissionRequest payload) {
    Claim__c claim = buildClaim(payload);
    insert claim;
    return [SELECT Id, Name FROM Claim__c WHERE Id = :claim.Id];
  }

  private static Claim__c buildClaim(ClaimSubmissionRequest payload) {
    if (payload == null) {
      throw new ClaimServiceException('Request body is required.');
    }
    if (String.isBlank(payload.region)) {
      throw new ClaimServiceException('region is required.');
    }

    if (!isValidId(payload.warrantyId, Warranty__c.SObjectType)) {
      throw new ClaimServiceException(
        'warrantyId is required and must be a valid Warranty record Id.'
      );
    }
    if ([SELECT COUNT() FROM Warranty__c WHERE Id = :payload.warrantyId] == 0) {
      throw new ClaimServiceException(
        'No Warranty found for the given warrantyId.'
      );
    }

    if (
      String.isNotBlank(payload.technicianId) &&
      !isValidId(payload.technicianId, Technician__c.SObjectType)
    ) {
      throw new ClaimServiceException(
        'technicianId must be a valid Technician record Id.'
      );
    }

    String recordTypeName = String.isNotBlank(payload.recordTypeName)
      ? payload.recordTypeName
      : 'Standard';
    Map<String, Schema.RecordTypeInfo> recordTypesByName = Schema.SObjectType.Claim__c.getRecordTypeInfosByDeveloperName();
    if (!recordTypesByName.containsKey(recordTypeName)) {
      throw new ClaimServiceException(
        'Unknown recordTypeName: ' + recordTypeName
      );
    }

    Claim__c claim = new Claim__c();
    claim.RecordTypeId = recordTypesByName.get(recordTypeName)
      .getRecordTypeId();
    claim.Warranty__c = payload.warrantyId;
    claim.Technician__c = String.isNotBlank(payload.technicianId)
      ? payload.technicianId
      : null;
    claim.Region__c = payload.region;
    claim.Status__c = String.isNotBlank(payload.status)
      ? payload.status
      : 'New';
    claim.Description__c = payload.description;
    claim.Claim_Amount__c = payload.claimAmount;
    claim.Date_Opened__c = payload.dateOpened != null
      ? payload.dateOpened
      : Date.today();
    return claim;
  }

  private static Boolean isValidId(
    String value,
    Schema.SObjectType expectedType
  ) {
    if (String.isBlank(value)) {
      return false;
    }
    try {
      Id parsedId = (Id) value;
      return parsedId.getSObjectType() == expectedType;
    } catch (Exception ex) {
      return false;
    }
  }

  public class ClaimSubmissionRequest {
    public String warrantyId;
    public String technicianId;
    public String status;
    public String region;
    public Decimal claimAmount;
    public String description;
    public Date dateOpened;
    public String recordTypeName;
  }

  public class ClaimServiceException extends Exception {
  }
}
