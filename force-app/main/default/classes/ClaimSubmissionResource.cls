@RestResource(urlMapping='/v1/claims/*')
global with sharing class ClaimSubmissionResource {
  @HttpPost
  global static ClaimSubmissionResponse submitClaim() {
    RestResponse res = RestContext.response;
    ClaimSubmissionResponse response = new ClaimSubmissionResponse();

    try {
      ClaimService.ClaimSubmissionRequest payload = (ClaimService.ClaimSubmissionRequest) JSON.deserialize(
        RestContext.request.requestBody.toString(),
        ClaimService.ClaimSubmissionRequest.class
      );

      Claim__c claim = ClaimService.createClaim(payload);

      response.success = true;
      response.claimId = claim.Id;
      response.claimNumber = claim.Name;
      res.statusCode = 201;
    } catch (ClaimService.ClaimServiceException ex) {
      response.success = false;
      response.message = ex.getMessage();
      res.statusCode = 400;
    } catch (Exception ex) {
      ErrorLogger.log('ClaimSubmissionResource', 'submitClaim', ex);
      response.success = false;
      response.message = 'An unexpected error occurred while submitting the claim.';
      res.statusCode = 500;
    }

    return response;
  }

  global class ClaimSubmissionResponse {
    global Boolean success;
    global String message;
    global Id claimId;
    global String claimNumber;
  }
}
