public without sharing class StockMovementService {

    public static void applyMovements(
        List<Stock_Movement__c> movements
    ) {
        Map<Id, Decimal> quantityChanges = new Map<Id, Decimal>();

        // 1. Aggregate quantity changes by Inventory ID
        for (Stock_Movement__c movement : movements) {

            Id inventoryId = movement.Inventory__c;

            if (inventoryId == null ||
                movement.Quantity__c == null ||
                movement.Quantity__c <= 0) {

                movement.addError(
                    'Inventory and positive quantity are required.'
                );
                continue;
            }

            Decimal change;

            if (movement.Movement_Type__c == 'Inbound') {
                change = movement.Quantity__c;
            } else if (movement.Movement_Type__c == 'Outbound') {
                change = -movement.Quantity__c;
            } else {
                movement.addError('Unsupported movement type.');
                continue;
            }

            if (!quantityChanges.containsKey(inventoryId)) {
                quantityChanges.put(inventoryId, 0);
            }

            quantityChanges.put(
                inventoryId,
                quantityChanges.get(inventoryId) + change
            );
        }

        if (quantityChanges.isEmpty()) {
            return;
        }

        // 2. Retrieve and lock related Inventory records
        Set<Id> inventoryIds = quantityChanges.keySet();

        List<Inventory__c> inventories = [
            SELECT Id,
                   Name,
                   Quantity__c,
                   Reserved_Quantity__c
            FROM Inventory__c
            WHERE Id IN :inventoryIds
            FOR UPDATE
        ];

        List<Inventory__c> inventoriesToUpdate =
            new List<Inventory__c>();

        Map<Id, String> inventoryErrors =
            new Map<Id, String>();

        // 3. Calculate new inventory quantities
        for (Inventory__c inventory : inventories) {

            Decimal reserved =
                inventory.Reserved_Quantity__c == null
                ? 0
                : inventory.Reserved_Quantity__c;

            Decimal newQuantity =
                inventory.Quantity__c +
                quantityChanges.get(inventory.Id);

            // 4. Validate available stock
            if (newQuantity < reserved) {

                inventoryErrors.put(
                    inventory.Id,
                    'Insufficient available stock for inventory: ' +
                    inventory.Name +
                    '. Available quantity: ' +
                    (inventory.Quantity__c - reserved)
                );

                continue;
            }

            inventory.Quantity__c = newQuantity;

            inventoriesToUpdate.add(inventory);
        }

        // 5. Display user-friendly errors
        for (Stock_Movement__c movement : movements) {

            if (inventoryErrors.containsKey(movement.Inventory__c)) {
                movement.addError(
                    inventoryErrors.get(movement.Inventory__c)
                );
            }
        }

        // 6. Update all valid Inventory records
        if (!inventoriesToUpdate.isEmpty()) {
            update inventoriesToUpdate;
        }
    }
}