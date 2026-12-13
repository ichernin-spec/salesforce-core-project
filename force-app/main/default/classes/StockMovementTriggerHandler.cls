public with sharing class StockMovementTriggerHandler {
    public StockMovementTriggerHandler(List<Stock_Movement__c> movements) {
        StockMovementService.applyMovements(movements);
    }
}
