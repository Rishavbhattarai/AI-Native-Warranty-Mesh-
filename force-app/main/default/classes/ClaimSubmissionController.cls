public with sharing class ClaimSubmissionController {
  @AuraEnabled(cacheable=true)
  public static List<WarrantyOption> getWarrantyOptions() {
    List<WarrantyOption> options = new List<WarrantyOption>();
    for (Warranty__c warranty : [
      SELECT Id, Product__r.Name, Status__c, Coverage_End_Date__c
      FROM Warranty__c
      WHERE Status__c IN ('Active', 'Expiring Soon')
      ORDER BY Product__r.Name
    ]) {
      options.add(new WarrantyOption(warranty));
    }
    return options;
  }

  @AuraEnabled
  public static ClaimResult submitClaim(String inputJson) {
    Savepoint sp = Database.setSavepoint();
    try {
      ClaimWizardInput input = (ClaimWizardInput) JSON.deserialize(
        inputJson,
        ClaimWizardInput.class
      );
      ClaimService.ClaimSubmissionRequest request = new ClaimService.ClaimSubmissionRequest();
      request.warrantyId = input.warrantyId;
      request.region = input.region;
      request.description = input.description;
      request.claimAmount = input.claimAmount;
      request.recordTypeName = input.recordTypeName;

      Claim__c claim = ClaimService.createClaim(request);

      if (input.lineItems != null && !input.lineItems.isEmpty()) {
        insert buildLineItems(claim.Id, input.lineItems);
      }

      ClaimResult result = new ClaimResult();
      result.claimId = claim.Id;
      result.claimNumber = claim.Name;
      return result;
    } catch (ClaimService.ClaimServiceException ex) {
      Database.rollback(sp);
      throw wrapAsAuraException(ex.getMessage());
    } catch (Exception ex) {
      Database.rollback(sp);
      ErrorLogger.log('ClaimSubmissionController', 'submitClaim', ex);
      throw wrapAsAuraException(
        'An unexpected error occurred while submitting the claim.'
      );
    }
  }

  private static List<Claim_Line_Item__c> buildLineItems(
    Id claimId,
    List<LineItemInput> lineItems
  ) {
    List<Claim_Line_Item__c> result = new List<Claim_Line_Item__c>();
    for (LineItemInput li : lineItems) {
      result.add(
        new Claim_Line_Item__c(
          Claim__c = claimId,
          Type__c = li.type,
          Description__c = li.description,
          Quantity__c = li.quantity,
          Unit_Cost__c = li.unitCost
        )
      );
    }
    return result;
  }

  private static AuraHandledException wrapAsAuraException(String message) {
    AuraHandledException ex = new AuraHandledException(message);
    ex.setMessage(message);
    return ex;
  }

  public class WarrantyOption {
    @AuraEnabled
    public Id warrantyId;
    @AuraEnabled
    public String label;

    public WarrantyOption(Warranty__c warranty) {
      this.warrantyId = warranty.Id;
      this.label =
        warranty.Product__r.Name +
        ' — ' +
        warranty.Status__c +
        ' (through ' +
        warranty.Coverage_End_Date__c.format() +
        ')';
    }
  }

  public class ClaimWizardInput {
    @AuraEnabled
    public String warrantyId;
    @AuraEnabled
    public String region;
    @AuraEnabled
    public String description;
    @AuraEnabled
    public Decimal claimAmount;
    @AuraEnabled
    public String recordTypeName;
    @AuraEnabled
    public List<LineItemInput> lineItems;
  }

  public class LineItemInput {
    @AuraEnabled
    public String type;
    @AuraEnabled
    public String description;
    @AuraEnabled
    public Decimal quantity;
    @AuraEnabled
    public Decimal unitCost;
  }

  public class ClaimResult {
    @AuraEnabled
    public Id claimId;
    @AuraEnabled
    public String claimNumber;
  }
}
