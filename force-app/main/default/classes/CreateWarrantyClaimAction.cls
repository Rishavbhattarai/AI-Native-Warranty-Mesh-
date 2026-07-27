public with sharing class CreateWarrantyClaimAction {
  public class Request {
    @InvocableVariable(label='Warranty Id or Number' required=true)
    public String warrantyIdentifier;
    @InvocableVariable(label='Region' required=true)
    public String region;
    @InvocableVariable(label='Description')
    public String description;
    @InvocableVariable(label='Claim Amount')
    public Decimal claimAmount;
  }

  public class Response {
    @InvocableVariable(label='Success')
    public Boolean success;
    @InvocableVariable(label='Claim Number')
    public String claimNumber;
    @InvocableVariable(label='Message')
    public String message;
  }

  @InvocableMethod(
    label='Create Warranty Claim'
    description='Creates a new warranty claim against an existing warranty, identified by its record Id or warranty number.'
    category='Warranty Claims'
  )
  public static List<Response> createClaim(List<Request> requests) {
    List<Response> responses = new List<Response>();
    for (Request req : requests) {
      responses.add(createOne(req));
    }
    return responses;
  }

  private static Response createOne(Request req) {
    Response res = new Response();
    try {
      Id warrantyId = resolveWarrantyId(req.warrantyIdentifier);
      if (warrantyId == null) {
        res.success = false;
        res.message =
          'No warranty found matching "' +
          req.warrantyIdentifier +
          '".';
        return res;
      }

      ClaimService.ClaimSubmissionRequest payload = new ClaimService.ClaimSubmissionRequest();
      payload.warrantyId = warrantyId;
      payload.region = req.region;
      payload.description = req.description;
      payload.claimAmount = req.claimAmount;

      Claim__c claim = ClaimService.createClaim(payload);
      res.success = true;
      res.claimNumber = claim.Name;
      res.message = 'Created claim ' + claim.Name + '.';
    } catch (Exception ex) {
      res.success = false;
      res.message = 'Unable to create claim: ' + ex.getMessage();
    }
    return res;
  }

  private static Id resolveWarrantyId(String identifier) {
    if (String.isBlank(identifier)) {
      return null;
    }
    try {
      Id parsedId = (Id) identifier;
      if (parsedId.getSObjectType() == Warranty__c.SObjectType) {
        return parsedId;
      }
    } catch (Exception ex) {
      // Not a well-formed Id — fall through to lookup by Name.
    }
    List<Warranty__c> warranties = [
      SELECT Id
      FROM Warranty__c
      WHERE Name = :identifier
      LIMIT 1
    ];
    return warranties.isEmpty() ? null : warranties[0].Id;
  }
}
