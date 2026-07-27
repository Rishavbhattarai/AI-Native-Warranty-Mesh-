Warranty__c warranty = [SELECT Id FROM Warranty__c LIMIT 1];

Claim__c claim = new Claim__c(
    Warranty__c = warranty.Id,
    Region__c = 'West',
    Status__c = 'New',
    Claim_Amount__c = 7500,
    Date_Opened__c = Date.today(),
    Description__c = 'High-value claim for approval process test.'
);
insert claim;

Approval.ProcessSubmitRequest submitRequest = new Approval.ProcessSubmitRequest();
submitRequest.setObjectId(claim.Id);
submitRequest.setSubmitterId(UserInfo.getUserId());
Approval.ProcessResult submitResult = Approval.process(submitRequest);
System.debug('Submitted: ' + submitResult.isSuccess() + ' | New Status: ' + submitResult.getInstanceStatus());

Claim__c afterSubmit = [SELECT Status__c FROM Claim__c WHERE Id = :claim.Id];
System.debug('Claim status after submit: ' + afterSubmit.Status__c);

List<Id> workItemIds = submitResult.getNewWorkitemIds();
Approval.ProcessWorkitemRequest approveRequest = new Approval.ProcessWorkitemRequest();
approveRequest.setWorkitemId(workItemIds[0]);
approveRequest.setAction('Approve');
approveRequest.setComments('Approved via test script.');
Approval.ProcessResult approveResult = Approval.process(approveRequest);
System.debug('Approved: ' + approveResult.isSuccess() + ' | Final Status: ' + approveResult.getInstanceStatus());

Claim__c afterApproval = [SELECT Status__c FROM Claim__c WHERE Id = :claim.Id];
System.debug('Claim status after approval: ' + afterApproval.Status__c);
System.debug('TEST CLAIM ID: ' + claim.Id);
