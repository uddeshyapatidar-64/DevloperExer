/**
 * @author Uddeshya Patidar
 * @date 2026-11-30
 *
 * @group Order Management
 *
 * @description Updates related Assets when an Order is shipped, setting their
 *              Status to Shipped and recording the actual shipping date.
 *
 * @see OrderDomain
 * @see OrderTriggerHandler
 */
public with sharing class OrderShippingService {

    /**
     * Updates all Assets related to the supplied shipped Orders.
     *
     * @param shippedOrders Orders whose Status has changed to Shipped.
     */
    public static void updateAssetsForShipping(List<Order> shippedOrders) {

        if (shippedOrders == null || shippedOrders.isEmpty()) {
            return;
        }

        Set<Id> orderIds = new Set<Id>();
        Map<Id, Date> shipDateByOrderId = new Map<Id, Date>();

        for (Order ord : shippedOrders) {
            orderIds.add(ord.Id);

            shipDateByOrderId.put(
                ord.Id,
                ord.Ship_Date__c == null
                    ? Date.today()
                    : ord.Ship_Date__c
            );
        }

        List<Asset> assetsToUpdate = [
            SELECT Id, Order__c
            FROM Asset
            WHERE Order__c IN :orderIds
        ];

        for (Asset asset : assetsToUpdate) {
            asset.Status = 'Shipped';
            asset.Actual_Ship_Date__c = shipDateByOrderId.get(asset.Order__c);
        }

        if (!assetsToUpdate.isEmpty()) {
            update assetsToUpdate;
        }
    }
}