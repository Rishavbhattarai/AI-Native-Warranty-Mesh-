public with sharing class GetClaimStatusAction {
  public class Request {
    @InvocableVariable(label='Claim Number' required=true)
    public String claimNumber;
  }

  public class Response {
    @InvocableVariable(label='Found')
    public Boolean found;
    @InvocableVariable(label='Status')
    public String status;
    @InvocableVariable(label='Region')
    public String region;
    @InvocableVariable(label='Technician Name')
    public String technicianName;
    @InvocableVariable(label='Product Name')
    public String productName;
    @InvocableVariable(label='Claim Amount')
    public Decimal claimAmount;
    @InvocableVariable(label='Description')
    public String description;
    @InvocableVariable(label='Message')
    public String message;
  }

  @InvocableMethod(
    label='Get Claim Status'
    description='Looks up a warranty claim by claim number and returns its current status and details.'
    category='Warranty Claims'
  )
  public static List<Response> getStatus(List<Request> requests) {
    List<Response> responses = new List<Response>();
    for (Request req : requests) {
      responses.add(lookUp(req.claimNumber));
    }
    return responses;
  }

  private static Response lookUp(String claimNumber) {
    Response res = new Response();

    List<Claim__c> claims = [
      SELECT
        Status__c,
        Region__c,
        Claim_Amount__c,
        Description__c,
        Technician__r.Name,
        Warranty__r.Product__r.Name
      FROM Claim__c
      WHERE Name = :claimNumber
      LIMIT 1
    ];

    if (claims.isEmpty()) {
      res.found = false;
      res.message = 'No claim found with number ' + claimNumber + '.';
      return res;
    }

    Claim__c claim = claims[0];
    res.found = true;
    res.status = claim.Status__c;
    res.region = claim.Region__c;
    res.technicianName = claim.Technician__r != null
      ? claim.Technician__r.Name
      : null;
    res.productName = claim.Warranty__r != null &&
      claim.Warranty__r.Product__r != null
      ? claim.Warranty__r.Product__r.Name
      : null;
    res.claimAmount = claim.Claim_Amount__c;
    res.description = claim.Description__c;
    res.message =
      'Claim ' +
      claimNumber +
      ' is currently ' +
      claim.Status__c +
      '.';
    return res;
  }
}
