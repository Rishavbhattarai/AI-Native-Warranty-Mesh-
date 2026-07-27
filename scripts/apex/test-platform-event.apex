Claim__c claim = [SELECT Id, Name, Status__c FROM Claim__c WHERE Status__c != 'Escalated' LIMIT 1];
System.debug('Escalating claim: ' + claim.Name);

claim.Status__c = 'Escalated';
update claim;

System.debug('TEST CLAIM ID: ' + claim.Id);
