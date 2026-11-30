/**
 * @author Uddeshya Patidar
 * @date 2026-11-29
 *
 * @group Order Management
 *
 * @description Coordinates business operations related to Orders.
 *
 * @see OrderTriggerHandler
 * @see OrderAssetService
 */
public with sharing class OrderDomain {

    /**
     * @description Processes newly activated Orders by creating
     *              Assets for their Software Order Products.
     *
     * @param activatedOrders Orders that have just been activated.
     */
    public static void handleActivation(List<Order> activatedOrders) {

        // Step 1: Create Assets.
        List<Asset> createdAssets =
            OrderAssetService.createAssets(activatedOrders);
    
        // Step 2: Create Entitlement.
        EntitlementService.createEntitlements(createdAssets);
    }
    
    public static void handleShipping(List<Order> shippedOrders) {
    
        // Step 3: Update related Assets.
        OrderShippingService.updateAssetsForShipping(shippedOrders);
    
        // Step 4: Create or activate Employer Portal Users.
        PortalUserService.ensurePortalAccess(shippedOrders);
    }
}