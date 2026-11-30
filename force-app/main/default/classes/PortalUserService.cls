/**
 * @author Uddeshya Patidar
 * @date 2026-11-30
 *
 * @group Order Management
 *
 * @description Handles Employer Portal access provisioning for Primary Support
 *              Contacts when an Order is shipped. Identifies eligible Contacts
 *              and enqueues asynchronous User creation or activation.
 *
 * @see OrderDomain
 * @see PortalUserQueueable
 */
public with sharing class PortalUserService {
	
    @TestVisible
	private static Boolean skipQueueableForTest = false;

    /**
     * Discription: Finds Primary Support contacts for shipped Orders
     * and queues their portal User processing.
     *
     * @param shippedOrders Orders whose Status changed to Shipped.
     */
    public static void ensurePortalAccess(List<Order> shippedOrders) {

        if (shippedOrders == null || shippedOrders.isEmpty()) {
            return;
        }

        Set<Id> opportunityIds = new Set<Id>();

        for (Order ord : shippedOrders) {
            if (ord.Opportunity__c != null) {
                opportunityIds.add(ord.Opportunity__c);
            }
        }

        if (opportunityIds.isEmpty()) {
            return;
        }

        Set<Id> contactIds = new Set<Id>();

        for (OpportunityContactRole contactRole : [
            SELECT ContactId
            FROM OpportunityContactRole
            WHERE OpportunityId IN :opportunityIds
            AND Role = 'Primary Support'
            AND ContactId != null
        ]) {
            contactIds.add(contactRole.ContactId);
        }

        if (contactIds.isEmpty()) {
            return;
        }
	
        if (!skipQueueableForTest) {
            System.enqueueJob(
                new PortalUserQueueable(contactIds)
            );
        }
    }
}