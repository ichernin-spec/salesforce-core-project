public with sharing class CaseController {
    
    @AuraEnabled(cacheable=true)
    public static List<Case> getCaseList() {
        List<Case> caseList = [SELECT CaseNumber, Status, Description FROM Case WHERE Status = 'New' LIMIT 5];
        
        SObjectAccessDecision securityDecision = Security.stripInaccessible(accessType.READABLE, caseList);
        List<Case> caseListAfterInAccessibleFieldRemoved = (List<Case>) securityDecision.getRecords();
        
        return caseList;
    }
}