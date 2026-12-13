trigger StockMovementTrigger on Stock_Movement__c (
    after insert
) {
    if (Trigger.isAfter && Trigger.isInsert) {
        StockMovementTriggerHandler.afterInsert(Trigger.new);
    }
}
