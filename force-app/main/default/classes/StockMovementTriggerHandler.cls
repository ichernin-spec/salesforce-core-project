public with sharing class StockMovementTriggerHandler {
    public static void afterInsert(List<Stock_Movement__c> movements) {
        StockMovementService.applyMovements(movements);
    }
}