/**
 * @description Test class for StockMovementTriggerHandler
 */
@isTest
private class StockMovementTriggerTest {

    @testSetup
    static void setupTestData() {
        Product2 bike = new Product2(
            Name = 'Test Bicycle',
            IsActive = true
        );

        Product2 tyre = new Product2(
            Name = 'Test Tyre',
            IsActive = true
        );

        insert new List<Product2>{ bike, tyre };

        List<Inventory__c> inventories =
            new List<Inventory__c>{

                new Inventory__c(
                    Name = 'Test Bicycle London',
                    Product__c = bike.Id,
                    Warehouse__c = 'London',
                    Quantity__c = 100,
                    Reserved_Quantity__c = 20,
                    Reorder_Level__c = 10
                ),

                new Inventory__c(
                    Name = 'Test Tyre London',
                    Product__c = tyre.Id,
                    Warehouse__c = 'London',
                    Quantity__c = 200,
                    Reserved_Quantity__c = 30,
                    Reorder_Level__c = 15
                )
            };

        insert inventories;
    }

    private static Inventory__c getInventory(String name) {

        return [
            SELECT Id,
                   Name,
                   Quantity__c,
                   Reserved_Quantity__c,
                   Available_Quantity__c
            FROM Inventory__c
            WHERE Name = :name
            LIMIT 1
        ];
    }

    private static Stock_Movement__c createMovement(
        Id inventoryId,
        String movementType,
        Decimal quantity
    ) {
        return new Stock_Movement__c(
            Inventory__c = inventoryId,
            Movement_Type__c = movementType,
            Quantity__c = quantity,
            Movement_Date__c = System.now()
        );
    }

    @isTest
    static void testInboudMovement() {
        Inventory__c inv = getInventory('Test Bicycle London');
        Stock_Movement__c movement = createMovement(
            inv.Id,
            'Inbound',
            50
        );

        Test.startTest();

        insert movement;

        Test.stopTest();

        Inventory__c result = getInventory('Test Bicycle London');

        Assert.areEqual(
            150,
            result.Quantity__c,
            'Inbound movement must increase inventory quantity.'
        );

        Assert.areEqual(
            20,
            result.Reserved_Quantity__c,
            'Reserved quantity must remain unchanged.'
        );
    

        Assert.areEqual(
            130,
            result.Available_Quantity__c,
            'Available quantity must be recalculated.'
        );
    }
}