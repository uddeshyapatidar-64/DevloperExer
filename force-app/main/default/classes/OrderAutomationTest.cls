/**
 * @author Uddeshya Patidar
 * @date 2026-11-30
 *
 * @group Order Management
 *
 * @description Tests Order Asset creation, Entitlement creation,
 *              shipping automation, and Flow-based Drip Campaign marking.
 *
 * @see OrderTrigger
 * @see OrderTriggerHandler
 * @see OrderDomain
 * @see OrderAssetService
 * @see EntitlementService
 * @see OrderShippingService
 * @see PortalUserService
 */
@IsTest
private class OrderAutomationTest {

    // ==================================================
    // TEST DATA WRAPPER
    // ==================================================

    private class TestData {
        Account accountRecord;
        Opportunity opportunityRecord;
        Contact primaryContact1;
        Contact primaryContact2;
        Contact decisionMaker;
        Id pricebookId;
    }

    // ==================================================
    // TEST DATA SETUP
    // ==================================================

    private static TestData createTestData() {

        TestData data = new TestData();

        data.pricebookId = Test.getStandardPricebookId();

        data.accountRecord = new Account(
            Name = 'HireDesk Test Account'
        );
        insert data.accountRecord;

        data.opportunityRecord = new Opportunity(
            Name = 'HireDesk Test Opportunity',
            AccountId = data.accountRecord.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert data.opportunityRecord;

        data.primaryContact1 = new Contact(
            FirstName = 'Primary',
            LastName = 'Support One',
            Email = 'primary1@example.com',
            AccountId = data.accountRecord.Id
        );

        data.primaryContact2 = new Contact(
            FirstName = 'Primary',
            LastName = 'Support Two',
            Email = 'primary2@example.com',
            AccountId = data.accountRecord.Id
        );

        data.decisionMaker = new Contact(
            FirstName = 'Decision',
            LastName = 'Maker',
            Email = 'decision@example.com',
            AccountId = data.accountRecord.Id
        );

        insert new List<Contact>{
            data.primaryContact1,
            data.primaryContact2,
            data.decisionMaker
        };

        insert new List<OpportunityContactRole>{
            new OpportunityContactRole(
                OpportunityId = data.opportunityRecord.Id,
                ContactId = data.primaryContact1.Id,
                Role = 'Primary Support',
                IsPrimary = true
            ),
            new OpportunityContactRole(
                OpportunityId = data.opportunityRecord.Id,
                ContactId = data.primaryContact2.Id,
                Role = 'Primary Support',
                IsPrimary = false
            ),
            new OpportunityContactRole(
                OpportunityId = data.opportunityRecord.Id,
                ContactId = data.decisionMaker.Id,
                Role = 'Decision Maker',
                IsPrimary = false
            )
        };

        return data;
    }

    // ==================================================
    // PRODUCT CREATION
    // ==================================================

    private static Product2 createProduct(
        String productName,
        String productCode,
        String family,
        Boolean isPoc
    ) {

        Product2 productRecord = new Product2(
            Name = productName,
            ProductCode = productCode,
            Family = family,
            IsActive = true,
            POC__c = isPoc
        );

        insert productRecord;

        PricebookEntry pricebookEntry = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            Product2Id = productRecord.Id,
            UnitPrice = 100,
            IsActive = true
        );

        insert pricebookEntry;

        return productRecord;
    }

    // ==================================================
    // ORDER CREATION
    // ==================================================

    private static Order createOrder(TestData data) {

        Order newOrder = new Order(
            AccountId = data.accountRecord.Id,
            Opportunity__c = data.opportunityRecord.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Pricebook2Id = data.pricebookId
        );

        insert newOrder;

        return newOrder;
    }

    // ==================================================
    // ORDER ITEM CREATION
    // ==================================================

    private static OrderItem buildOrderItem(
        Order orderRecord,
        Id pricebookEntryId,
        Decimal quantity
    ) {

        return new OrderItem(
            OrderId = orderRecord.Id,
            PricebookEntryId = pricebookEntryId,
            Quantity = quantity,
            UnitPrice = 100
        );
    }

    // ==================================================
    // BUSINESS HOURS CONFIGURATION
    // ==================================================

    private static void configureBusinessHoursForTest() {

        BusinessHours defaultBusinessHours = [
            SELECT Id
            FROM BusinessHours
            WHERE IsDefault = true
            LIMIT 1
        ];

        EntitlementService.businessHoursIdOverride =
            defaultBusinessHours.Id;
    }

    // ==================================================
    // STEP 1 AND STEP 2 TESTS
    // ==================================================

    /**
     * Tests Asset and Entitlement creation during Order activation.
     *
     * Covers:
     * - Multiple Software units
     * - POC and non-POC products
     * - Hardware exclusion
     * - Entitlement end dates
     * - Primary Support contacts
     */
    @IsTest
    static void testAssetAndEntitlementCreation() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        Product2 standardSoftware = createProduct(
            'Standard Software',
            'SW-001',
            'Software',
            false
        );

        Product2 pocSoftware = createProduct(
            'POC Software',
            'SW-POC',
            'Software',
            true
        );

        Product2 hardwareProduct = createProduct(
            'Hardware Product',
            'HW-001',
            'Hardware',
            false
        );

        Order orderRecord = createOrder(data);

        Set<Id> productIds = new Set<Id>{
            standardSoftware.Id,
            pocSoftware.Id,
            hardwareProduct.Id
        };

        Map<Id, Id> pricebookEntryByProductId =
            new Map<Id, Id>();

        for (PricebookEntry pbe : [
            SELECT Id, Product2Id
            FROM PricebookEntry
            WHERE Product2Id IN :productIds
        ]) {
            pricebookEntryByProductId.put(
                pbe.Product2Id,
                pbe.Id
            );
        }

        insert new List<OrderItem>{
            buildOrderItem(
                orderRecord,
                pricebookEntryByProductId.get(standardSoftware.Id),
                8
            ),
            buildOrderItem(
                orderRecord,
                pricebookEntryByProductId.get(pocSoftware.Id),
                1
            ),
            buildOrderItem(
                orderRecord,
                pricebookEntryByProductId.get(hardwareProduct.Id),
                2
            )
        };

        Test.startTest();

        orderRecord.Status = 'Activated';
        update orderRecord;

        Test.stopTest();

        // Verify Assets.
        List<Asset> createdAssets = [
            SELECT Id,
                   Name,
                   AccountId,
                   Opportunity__c,
                   Order__c,
                   Product2Id,
                   Price,
                   PurchaseDate,
                   Status,
                   Quantity
            FROM Asset
            WHERE Order__c = :orderRecord.Id
        ];

        System.assertEquals(
            9,
            createdAssets.size(),
            'Nine Software Assets should be created.'
        );

        Set<Id> assetIds = new Set<Id>();

        for (Asset asset : createdAssets) {

            assetIds.add(asset.Id);

            System.assertEquals(
                data.accountRecord.Id,
                asset.AccountId
            );

            System.assertEquals(
                data.opportunityRecord.Id,
                asset.Opportunity__c
            );

            System.assertEquals(
                orderRecord.Id,
                asset.Order__c
            );

            System.assertEquals(100, asset.Price);
            System.assertEquals(Date.today(), asset.PurchaseDate);
            System.assertEquals('Purchased', asset.Status);
            System.assertEquals(1, asset.Quantity);
        }

        // Verify Entitlements.
        List<Entitlement> createdEntitlements = [
            SELECT Id,
                   Name,
                   AccountId,
                   AssetId,
                   StartDate,
                   EndDate,
                   BusinessHoursId
            FROM Entitlement
            WHERE AssetId IN :assetIds
        ];

        System.assertEquals(
            9,
            createdEntitlements.size(),
            'One Entitlement should be created for each Asset.'
        );

        Map<Id, Asset> assetById =
            new Map<Id, Asset>(createdAssets);

        for (Entitlement entitlement : createdEntitlements) {

            Asset relatedAsset =
                assetById.get(entitlement.AssetId);

            System.assertEquals(
                data.accountRecord.Id,
                entitlement.AccountId
            );

            System.assertEquals(
                relatedAsset.PurchaseDate,
                entitlement.StartDate
            );

            System.assertNotEquals(
                null,
                entitlement.BusinessHoursId
            );

            Boolean isPocProduct =
                relatedAsset.Product2Id == pocSoftware.Id;

            Date expectedEndDate =
                entitlement.StartDate.addDays(
                    isPocProduct ? 90 : 365
                );

            System.assertEquals(
                expectedEndDate,
                entitlement.EndDate,
                'Entitlement end date should depend on POC status.'
            );

            System.assertEquals(
                'Ent ' + relatedAsset.Name.substringAfter('Asset '),
                entitlement.Name
            );
        }

        // Verify Entitlement Contacts.
        Set<Id> entitlementIds = new Set<Id>();

        for (Entitlement entitlement : createdEntitlements) {
            entitlementIds.add(entitlement.Id);
        }

        List<EntitlementContact> entitlementContacts = [
            SELECT Id, EntitlementId, ContactId
            FROM EntitlementContact
            WHERE EntitlementId IN :entitlementIds
        ];

        System.assertEquals(
            18,
            entitlementContacts.size(),
            'Each Entitlement should have two Primary Support contacts.'
        );

        Set<Id> expectedContactIds = new Set<Id>{
            data.primaryContact1.Id,
            data.primaryContact2.Id
        };

        for (EntitlementContact ec : entitlementContacts) {

            System.assert(
                expectedContactIds.contains(ec.ContactId),
                'Only Primary Support contacts should be associated.'
            );
        }
    }

    /**
     * Ensures repeated updates do not create duplicate Assets
     * or Entitlements.
     */
    @IsTest
    static void testNoDuplicateCreationOnRepeatedUpdate() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        Product2 softwareProduct = createProduct(
            'Duplicate Test Software',
            'DUP-001',
            'Software',
            false
        );

        Order orderRecord = createOrder(data);

        PricebookEntry pbe = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :softwareProduct.Id
            AND Pricebook2Id = :data.pricebookId
            LIMIT 1
        ];

        insert buildOrderItem(orderRecord, pbe.Id, 2);

        orderRecord.Status = 'Activated';
        update orderRecord;

        orderRecord.Description = 'Updated description';
        update orderRecord;

        List<Asset> assets = [
            SELECT Id
            FROM Asset
            WHERE Order__c = :orderRecord.Id
        ];

        System.assertEquals(
            2,
            assets.size(),
            'Repeated updates must not create duplicate Assets.'
        );

        Set<Id> assetIds = new Map<Id, Asset>(assets).keySet();

        Integer entitlementCount = [
            SELECT COUNT()
            FROM Entitlement
            WHERE AssetId IN :assetIds
        ];

        System.assertEquals(
            2,
            entitlementCount,
            'Repeated updates must not create duplicate Entitlements.'
        );
    }

    /**
     * Tests bulk activation of 50 Orders.
     */
    @IsTest
    static void testBulkActivationOf50Orders() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        Product2 softwareProduct = createProduct(
            'Bulk Activation Software',
            'BULK-001',
            'Software',
            false
        );

        PricebookEntry pbe = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :softwareProduct.Id
            AND Pricebook2Id = :data.pricebookId
            LIMIT 1
        ];

        List<Order> ordersToInsert = new List<Order>();

        for (Integer i = 0; i < 50; i++) {

            ordersToInsert.add(new Order(
                AccountId = data.accountRecord.Id,
                Opportunity__c = data.opportunityRecord.Id,
                EffectiveDate = Date.today(),
                Status = 'Draft',
                Pricebook2Id = data.pricebookId
            ));
        }

        insert ordersToInsert;

        List<OrderItem> orderItems = new List<OrderItem>();

        for (Order orderRecord : ordersToInsert) {
            orderItems.add(
                buildOrderItem(orderRecord, pbe.Id, 1)
            );
        }

        insert orderItems;

        for (Order orderRecord : ordersToInsert) {
            orderRecord.Status = 'Activated';
        }

        Test.startTest();

        update ordersToInsert;

        Test.stopTest();

        Set<Id> orderIds =
            new Map<Id, Order>(ordersToInsert).keySet();

        List<Asset> createdAssets = [
            SELECT Id
            FROM Asset
            WHERE Order__c IN :orderIds
        ];

        System.assertEquals(
            50,
            createdAssets.size(),
            'Bulk activation should create 50 Assets.'
        );

        Set<Id> assetIds =
            new Map<Id, Asset>(createdAssets).keySet();

        Integer entitlementCount = [
            SELECT COUNT()
            FROM Entitlement
            WHERE AssetId IN :assetIds
        ];

        System.assertEquals(
            50,
            entitlementCount,
            'Bulk activation should create 50 Entitlements.'
        );

        Integer contactCount = [
            SELECT COUNT()
            FROM EntitlementContact
            WHERE EntitlementId IN (
                SELECT Id
                FROM Entitlement
                WHERE AssetId IN :assetIds
            )
        ];

        System.assertEquals(
            100,
            contactCount,
            'Each Entitlement should have two Primary Support contacts.'
        );
    }

    // ==================================================
    // STEP 3 — SHIPPING TESTS
    // ==================================================

    /**
     * Tests shipping when Order Ship Date is populated.
     */
    @IsTest
    static void testShippingWithShipDate() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        Product2 softwareProduct = createProduct(
            'Shipping Software',
            'SHIP-001',
            'Software',
            false
        );

        Order orderRecord = createOrder(data);

        PricebookEntry pbe = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :softwareProduct.Id
            AND Pricebook2Id = :data.pricebookId
            LIMIT 1
        ];

        insert buildOrderItem(orderRecord, pbe.Id, 2);

        // Activate Order to create Assets and Entitlements.
        orderRecord.Status = 'Activated';
        update orderRecord;

        List<Asset> assetsBeforeShipping = [
            SELECT Id, Status, Actual_Ship_Date__c
            FROM Asset
            WHERE Order__c = :orderRecord.Id
        ];

        System.assertEquals(2, assetsBeforeShipping.size());

        for (Asset asset : assetsBeforeShipping) {
            System.assertEquals('Purchased', asset.Status);
            System.assertEquals(
                null,
                asset.Actual_Ship_Date__c,
                'Actual Ship Date should be empty before shipping.'
            );
        }

        // Ship the Order with a specified date.
        Date expectedShipDate = Date.today();

        orderRecord.Status = 'Shipped';
        orderRecord.Ship_Date__c = expectedShipDate;

        // Keep this test focused on Asset shipping.
        PortalUserService.skipQueueableForTest = true;

        Test.startTest();

        update orderRecord;

        Test.stopTest();

        List<Asset> shippedAssets = [
            SELECT Id, Status, Actual_Ship_Date__c
            FROM Asset
            WHERE Order__c = :orderRecord.Id
        ];

        System.assertEquals(2, shippedAssets.size());

        for (Asset asset : shippedAssets) {

            System.assertEquals('Shipped', asset.Status);

            System.assertEquals(
                expectedShipDate,
                asset.Actual_Ship_Date__c,
                'Asset should receive the Order Ship Date.'
            );
        }
    }

    /**
     * Tests shipping when Order Ship Date is empty.
     * Asset Actual Ship Date should default to today.
     */
    @IsTest
    static void testShippingWithEmptyShipDate() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        Product2 softwareProduct = createProduct(
            'Shipping Software',
            'SHIP-002',
            'Software',
            false
        );

        Order orderRecord = createOrder(data);

        PricebookEntry pbe = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :softwareProduct.Id
            AND Pricebook2Id = :data.pricebookId
            LIMIT 1
        ];

        insert buildOrderItem(orderRecord, pbe.Id, 3);

        // Activate Order.
        orderRecord.Status = 'Activated';
        update orderRecord;

        // Ship without setting Ship_Date__c.
        orderRecord.Status = 'Shipped';
        orderRecord.Ship_Date__c = null;

        PortalUserService.skipQueueableForTest = true;

        Test.startTest();

        update orderRecord;

        Test.stopTest();

        List<Asset> shippedAssets = [
            SELECT Id, Status, Actual_Ship_Date__c
            FROM Asset
            WHERE Order__c = :orderRecord.Id
        ];

        System.assertEquals(3, shippedAssets.size());

        for (Asset asset : shippedAssets) {

            System.assertEquals('Shipped', asset.Status);

            System.assertEquals(
                Date.today(),
                asset.Actual_Ship_Date__c,
                'Empty Order Ship Date should default to today.'
            );
        }
    }

    /**
     * Tests bulk shipping of 50 Orders.
     */
    @IsTest
    static void testBulkShippingOf50Orders() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        Product2 softwareProduct = createProduct(
            'Bulk Shipping Software',
            'SHIP-BULK',
            'Software',
            false
        );

        PricebookEntry pbe = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :softwareProduct.Id
            AND Pricebook2Id = :data.pricebookId
            LIMIT 1
        ];

        List<Order> ordersToInsert = new List<Order>();

        for (Integer i = 0; i < 50; i++) {

            ordersToInsert.add(new Order(
                AccountId = data.accountRecord.Id,
                Opportunity__c = data.opportunityRecord.Id,
                EffectiveDate = Date.today(),
                Status = 'Draft',
                Pricebook2Id = data.pricebookId
            ));
        }

        insert ordersToInsert;

        List<OrderItem> orderItems = new List<OrderItem>();

        for (Order orderRecord : ordersToInsert) {
            orderItems.add(
                buildOrderItem(orderRecord, pbe.Id, 1)
            );
        }

        insert orderItems;

        // Activate all 50 Orders.
        for (Order orderRecord : ordersToInsert) {
            orderRecord.Status = 'Activated';
        }

        update ordersToInsert;

        // Prepare all Orders for shipping.
        Date expectedShipDate = Date.today();

        for (Order orderRecord : ordersToInsert) {
            orderRecord.Status = 'Shipped';
            orderRecord.Ship_Date__c = expectedShipDate;
        }

        PortalUserService.skipQueueableForTest = true;

        Test.startTest();

        // Ship all 50 Orders in one DML operation.
        update ordersToInsert;

        Test.stopTest();

        Set<Id> orderIds =
            new Map<Id, Order>(ordersToInsert).keySet();

        List<Asset> shippedAssets = [
            SELECT Id,
                   Order__c,
                   Status,
                   Actual_Ship_Date__c
            FROM Asset
            WHERE Order__c IN :orderIds
        ];

        System.assertEquals(
            50,
            shippedAssets.size(),
            'All 50 Orders should have one Asset each.'
        );

        for (Asset asset : shippedAssets) {

            System.assertEquals(
                'Shipped',
                asset.Status,
                'Every Asset should have Shipped status.'
            );

            System.assertEquals(
                expectedShipDate,
                asset.Actual_Ship_Date__c,
                'Every Asset should have the correct shipping date.'
            );
        }
    }

    // ==================================================
    // STEP 5 — DRIP CAMPAIGN FLOW TEST
    // ==================================================

    /**
     * Tests that the record-triggered Flow marks all Primary Support
     * Contacts when an Order is shipped, but does not mark
     * Decision Maker Contacts.
     *
     * Also verifies that an already-marked Contact remains marked.
     */
    @IsTest
    static void testDripCampaignFlowOnOrderShipping() {

        configureBusinessHoursForTest();

        TestData data = createTestData();

        // Verify that test data contains two Primary Support Roles.
        List<OpportunityContactRole> supportRoles = [
            SELECT Id, ContactId, Role, OpportunityId
            FROM OpportunityContactRole
            WHERE OpportunityId = :data.opportunityRecord.Id
            AND Role = 'Primary Support'
        ];

        System.assertEquals(
            2,
            supportRoles.size(),
            'Test data should contain two Primary Support Contact Roles.'
        );

        Product2 softwareProduct = createProduct(
            'Drip Campaign Software',
            'DRIP-001',
            'Software',
            false
        );

        Order orderRecord = createOrder(data);

        PricebookEntry pbe = [
            SELECT Id
            FROM PricebookEntry
            WHERE Product2Id = :softwareProduct.Id
            AND Pricebook2Id = :data.pricebookId
            LIMIT 1
        ];

        insert buildOrderItem(orderRecord, pbe.Id, 2);

        // One Primary Support Contact is already marked.
        data.primaryContact1.Drip_Campaign__c = true;
        update data.primaryContact1;

        // Activate the Order first.
        orderRecord.Status = 'Activated';
        update orderRecord;

        // Ship the Order.
        orderRecord.Status = 'Shipped';
        orderRecord.Ship_Date__c = Date.today();

        // Skip only asynchronous Portal User provisioning.
        // The record-triggered Flow still executes automatically.
        PortalUserService.skipQueueableForTest = true;

        Test.startTest();

        update orderRecord;

        Test.stopTest();

        // Retrieve all three Contacts.
        Set<Id> testContactIds = new Set<Id>{
            data.primaryContact1.Id,
            data.primaryContact2.Id,
            data.decisionMaker.Id
        };

        Map<Id, Contact> contactsById = new Map<Id, Contact>([
            SELECT Id, Drip_Campaign__c
            FROM Contact
            WHERE Id IN :testContactIds
        ]);

        // Already-marked Primary Support Contact should remain marked.
        System.assertEquals(
            true,
            contactsById.get(data.primaryContact1.Id).Drip_Campaign__c,
            'Already-marked Primary Support Contact should remain marked.'
        );

        // Unmarked Primary Support Contact should become marked.
        System.assertEquals(
            true,
            contactsById.get(data.primaryContact2.Id).Drip_Campaign__c,
            'Unmarked Primary Support Contact should be marked.'
        );

        // Decision Maker should not be marked.
        System.assertEquals(
            false,
            contactsById.get(data.decisionMaker.Id).Drip_Campaign__c,
            'Decision Maker should not be marked.'
        );
    }
}