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

     
    @isTest
    static void testOutboundMovement() {

        Inventory__c inventory =
            getInventory('Test Bicycle London');

        Stock_Movement__c movement = createMovement(
            inventory.Id,
            'Outbound',
            30
       );

       Test.startTest();

       insert movement;

       Test.stopTest();

        Inventory__c result =
            getInventory('Test Bicycle London');

        Assert.areEqual(
            70,
            result.Quantity__c,
            'Outbound movement must decrease inventory quantity.'
       );

        Assert.areEqual(
            50,
            result.Available_Quantity__c
        );
    }

    @isTest
    static void testOutboundAllAvailableStock() {

        Inventory__c inventory =
           getInventory('Test Bicycle London');

        Stock_Movement__c movement = createMovement(
            inventory.Id,
            'Outbound',
            80
        );

        Test.startTest();

        insert movement;

        Test.stopTest();

        Inventory__c result =
            getInventory('Test Bicycle London');

        Assert.areEqual(20, result.Quantity__c);
        Assert.areEqual(20, result.Reserved_Quantity__c);
        Assert.areEqual(0,  result.Available_Quantity__c);
    }

    @isTest
    static void testInsufficientStock() {

        Inventory__c inventory =
            getInventory('Test Bicycle London');

        Stock_Movement__c movement = createMovement(
            inventory.Id,
            'Outbound',
            81
        );

        Test.startTest();

        Database.SaveResult result =
            Database.insert(movement, false);

        Test.stopTest();

        Assert.isFalse(
            result.isSuccess(),
            'Movement must be rejected.'
        );

        Assert.areEqual(
            StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
         result.getErrors()[0].getStatusCode()
        );

        Assert.isTrue(
            result.getErrors()[0].getMessage().contains(
                'Insufficient available stock'
            ),
            'Expected a user-friendly error message.'
        );

        Inventory__c updatedInventory =
            getInventory('Test Bicycle London');

        Assert.areEqual(
            100,
            updatedInventory.Quantity__c,
            'Inventory must remain unchanged.'
       );

        Integer movementCount = [
            SELECT COUNT()
            FROM Stock_Movement__c
            WHERE Inventory__c = :inventory.Id
        ];

        Assert.areEqual(
            0,
            movementCount,
            'Rejected movement must not be saved.'
       );
    }


    @isTest
    static void testZeroQuantity() {

        Inventory__c inventory =
            getInventory('Test Bicycle London');

        Stock_Movement__c movement = createMovement(
            inventory.Id,
            'Inbound',
            0
        );

        Test.startTest();

        Database.SaveResult result =
            Database.insert(movement, false);

        Test.stopTest();

        Assert.isFalse(
            result.isSuccess(),
            'Zero movement quantity must be rejected.'
        );

        Assert.areEqual(
            StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
            result.getErrors()[0].getStatusCode()
        );

        Assert.areEqual(
            100,
            getInventory('Test Bicycle London').Quantity__c
        );
    }


    @isTest
    static void testBulkInboundMovements() {

        Inventory__c inventory =
            getInventory('Test Bicycle London');

        List<Stock_Movement__c> movements =
            new List<Stock_Movement__c>();

        for (Integer i = 0; i < 200; i++) {

            movements.add(
                createMovement(
                    inventory.Id,
                    'Inbound',
                    1
                )
            );
        }

        Test.startTest();

        insert movements;

        Test.stopTest();

        Inventory__c result =
            getInventory('Test Bicycle London');

        Assert.areEqual(
            300,
            result.Quantity__c,
            'All 200 movements must be applied.'
        );

        Integer movementCount = [
            SELECT COUNT()
            FROM Stock_Movement__c
            WHERE Inventory__c = :inventory.Id
        ];

        Assert.areEqual(200, movementCount);
    }

    @isTest
    static void testMultipleInventories() {

        Inventory__c bike =
            getInventory('Test Bicycle London');

         Inventory__c tyre =
            getInventory('Test Tyre London');

        List<Stock_Movement__c> movements =
            new List<Stock_Movement__c>{

                createMovement(bike.Id, 'Inbound', 50),
                createMovement(bike.Id, 'Outbound', 20),
                createMovement(bike.Id, 'Inbound', 10),

                createMovement(tyre.Id, 'Inbound', 100),
                createMovement(tyre.Id, 'Outbound', 30)
            };

        Test.startTest();

        insert movements;

        Test.stopTest();

        Assert.areEqual(
            140,
            getInventory('Test Bicycle London').Quantity__c
        );

        Assert.areEqual(
            270,
            getInventory('Test Tyre London').Quantity__c
        );
    }

    @isTest
    static void testTransactionRollback() {

        Inventory__c bike =
            getInventory('Test Bicycle London');

        Inventory__c tyre =
            getInventory('Test Tyre London');

        List<Stock_Movement__c> movements =
            new List<Stock_Movement__c>{

            createMovement(bike.Id, 'Inbound', 50),
             createMovement(tyre.Id, 'Outbound', 500)
        };

        Boolean exceptionThrown = false;

        Test.startTest();

    try {

        insert movements;

    } catch (DmlException e) {

        exceptionThrown = true;

        Assert.isTrue(
            e.getMessage().contains(
                'Insufficient available stock'
            )
        );
    }

    Test.stopTest();

    Assert.isTrue(
        exceptionThrown,
        'Expected DmlException was not thrown.'
    );

    Assert.areEqual(
        100,
        getInventory('Test Bicycle London').Quantity__c,
        'Valid inventory update must also be rolled back.'
    );

    Assert.areEqual(
        200,
        getInventory('Test Tyre London').Quantity__c
    );

    Integer movementCount = [
        SELECT COUNT()
        FROM Stock_Movement__c
    ];

    Assert.areEqual(
        0,
        movementCount,
        'No movements should be saved.'
    );
    }
}