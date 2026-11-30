/**
 * @author Uddeshya Patidar
 * @date 2026-11-29
 *
 * @group Order Management
 *
 * @description Handles Order trigger events and delegates
 *              business operations to the Order Domain.
 *
 * @see OrderTrigger
 * @see OrderDomain
 */
public with sharing class OrderTriggerHandler {

    /**
     * @description Handles Order after update events.
     *              Identifies Orders that have just been activated
     *              and delegates Asset creation to the Domain layer.
     *
     * @param newOrders Updated Order records.
     * @param oldMap Previous versions of Order records.
     */
    public static void handleAfterUpdate(
        List<Order> newOrders,
        Map<Id, Order> oldMap
    ) {
        List<Order> activatedOrders = new List<Order>();
        List<Order> shippedOrders = new List<Order>();
    
        for (Order currentOrder : newOrders) {
            Order oldOrder = oldMap.get(currentOrder.Id);
    
            if (
                currentOrder.Status == 'Activated' &&
                oldOrder.Status != 'Activated'
            ) {
                activatedOrders.add(currentOrder);
            }
    
            if (
                currentOrder.Status == 'Shipped' &&
                oldOrder.Status != 'Shipped'
            ) {
                shippedOrders.add(currentOrder);
            }
        }
    	
        if (!activatedOrders.isEmpty()) {
            OrderDomain.handleActivation(activatedOrders);
        }
    
        if (!shippedOrders.isEmpty()) {
            OrderDomain.handleShipping(shippedOrders);
        }
    }

}