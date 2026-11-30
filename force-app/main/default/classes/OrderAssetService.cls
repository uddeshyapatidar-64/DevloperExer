/**
 * @author Uddeshya Patidar
 * @date 2026-11-29
 *
 * @group Order Management
 *
 * @description Creates individual Assets for every unit of
 *              Software products purchased through activated Orders.
 *
 * @see OrderDomain
 */
public with sharing class OrderAssetService {

    /**
     * @description Creates one Asset for each unit of every
     *              Software Order Product belonging to the
     *              supplied activated Orders.
     *
     * @param activatedOrders Orders that have just been activated.
     */
    public static List<Asset> createAssets(List<Order> activatedOrders) {

        Set<Id> orderIds = new Set<Id>();

        for (Order ord : activatedOrders) {
            orderIds.add(ord.Id);
        }

        if (orderIds.isEmpty()) {
            return new List<Asset>();
        }

        List<OrderItem> orderItems = [
            SELECT Id,
                   OrderId,
                   Product2Id,
                   Quantity,
                   UnitPrice,
                   Product2.Name,
                   Product2.ProductCode,
                   Product2.Family,
                   Order.OrderNumber,
                   Order.AccountId,
                   Order.Opportunity__c
            FROM OrderItem
            WHERE OrderId IN :orderIds
            AND Product2.Family = 'Software'
        ];

        List<Asset> assetsToInsert = new List<Asset>();

        Map<String, Integer> sequenceByOrderProduct =
            new Map<String, Integer>();

        for (OrderItem item : orderItems) {

            if (item.Quantity == null || item.Quantity <= 0) {
                continue;
            }

            String orderNumber = item.Order.OrderNumber;
            String productCode = item.Product2.ProductCode;

            if (String.isBlank(productCode)) {
                productCode = item.Product2.Name;
            }

            String sequenceKey =
                String.valueOf(item.OrderId) + '-' +
                String.valueOf(item.Product2Id);

            Integer currentSequence =
                sequenceByOrderProduct.containsKey(sequenceKey)
                ? sequenceByOrderProduct.get(sequenceKey)
                : 0;

            Integer unitCount = item.Quantity.intValue();

            for (Integer i = 1; i <= unitCount; i++) {

                currentSequence++;

                Asset newAsset = new Asset();

                newAsset.Name =
                    'Asset ' + orderNumber + ' ' +
                    productCode + ' - ' + currentSequence;

                newAsset.AccountId = item.Order.AccountId;
                newAsset.Opportunity__c = item.Order.Opportunity__c;
                newAsset.Order__c = item.OrderId;

                newAsset.Product2Id = item.Product2Id;
                newAsset.Price = item.UnitPrice;

                newAsset.PurchaseDate = Date.today();
                newAsset.Status = 'Purchased';
                newAsset.Quantity = 1;

                assetsToInsert.add(newAsset);
            }

            sequenceByOrderProduct.put(
                sequenceKey,
                currentSequence
            );
        }

        if (!assetsToInsert.isEmpty()) {
            insert assetsToInsert;
        }
        
        return assetsToInsert;
    }
}