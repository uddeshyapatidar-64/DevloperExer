/**
 * @author Uddeshya Patidar
 * @date 2026-11-29
 *
 * @group Order Management
 *
 * @description Creates support Entitlements and associates
 *              Primary Support Contacts with each Entitlement.
 *
 * @see OrderDomain
 */
public with sharing class EntitlementService {

    private static final String BUSINESS_HOURS_NAME =
        'HireDesk Support Hours';

    private static final String PRIMARY_SUPPORT_ROLE =
        'Primary Support';
    
    @TestVisible
    private static Id businessHoursIdOverride;

    /**
     * @description Creates one Entitlement for each supplied Asset
     *              and associates all Primary Support Contacts
     *              from the related Order's Opportunity.
     *
     * @param createdAssets Assets created during Order activation.
     */
    public static void createEntitlements(List<Asset> createdAssets) {

        if (createdAssets == null || createdAssets.isEmpty()) {
            return;
        }

        Set<Id> assetIds = new Set<Id>();

        for (Asset asset : createdAssets) {
            if (asset.Id != null) {
                assetIds.add(asset.Id);
            }
        }

        if (assetIds.isEmpty()) {
            return;
        }

        List<Asset> assets = [
            SELECT Id,
                   Name,
                   AccountId,
                   Order__c,
                   Order__r.Opportunity__c,
                   Product2.POC__c,
                   PurchaseDate
            FROM Asset
            WHERE Id IN :assetIds
        ];

        List<BusinessHours> businessHoursRecords = [
            SELECT Id
            FROM BusinessHours
            WHERE Name = :BUSINESS_HOURS_NAME
            AND IsActive = true
            LIMIT 1
        ];

        if (businessHoursRecords.isEmpty()) {
            throw new IllegalArgumentException(
                'Active Business Hours record "' +
                BUSINESS_HOURS_NAME + '" was not found.'
            );
        }

        Id businessHoursId = businessHoursRecords[0].Id;

        Set<Id> opportunityIds = new Set<Id>();

        for (Asset asset : assets) {
            if (
                asset.Order__r != null &&
                asset.Order__r.Opportunity__c != null
            ) {
                opportunityIds.add(
                    asset.Order__r.Opportunity__c
                );
            }
        }

        Map<Id, Set<Id>> contactsByOpportunity =
            new Map<Id, Set<Id>>();

        if (!opportunityIds.isEmpty()) {

            List<OpportunityContactRole> contactRoles = [
                SELECT OpportunityId, ContactId
                FROM OpportunityContactRole
                WHERE OpportunityId IN :opportunityIds
                AND Role = :PRIMARY_SUPPORT_ROLE
                AND ContactId != null
            ];

            for (OpportunityContactRole contactRole : contactRoles) {

                if (!contactsByOpportunity.containsKey(
                    contactRole.OpportunityId
                )) {
                    contactsByOpportunity.put(
                        contactRole.OpportunityId,
                        new Set<Id>()
                    );
                }

                contactsByOpportunity.get(
                    contactRole.OpportunityId
                ).add(contactRole.ContactId);
            }
        }

        Set<Id> assetsWithEntitlements = new Set<Id>();

        for (Entitlement existingEntitlement : [
            SELECT AssetId
            FROM Entitlement
            WHERE AssetId IN :assetIds
        ]) {
            assetsWithEntitlements.add(
                existingEntitlement.AssetId
            );
        }

        List<Entitlement> entitlementsToInsert =
            new List<Entitlement>();

        Map<Id, Set<Id>> contactsByAsset =
            new Map<Id, Set<Id>>();

        for (Asset asset : assets) {

            if (assetsWithEntitlements.contains(asset.Id)) {
                continue;
            }

            Date startDate = asset.PurchaseDate;

            if (startDate == null) {
                throw new IllegalArgumentException(
                    'Purchase Date is missing for Asset: ' +
                    asset.Id
                );
            }

            Integer entitlementDays =
                asset.Product2.POC__c ? 90 : 365;

            Date endDate = startDate.addDays(entitlementDays);

            String assetSuffix = asset.Name.startsWith('Asset ')
                ? asset.Name.substring(6)
                : asset.Name;

            Entitlement newEntitlement = new Entitlement();

            newEntitlement.Name = 'Ent ' + assetSuffix;
            newEntitlement.AccountId = asset.AccountId;
            newEntitlement.AssetId = asset.Id;
            newEntitlement.StartDate = startDate;
            newEntitlement.EndDate = endDate;
            newEntitlement.BusinessHoursId = businessHoursId;

            entitlementsToInsert.add(newEntitlement);

            Id opportunityId =
                asset.Order__r == null
                ? null
                : asset.Order__r.Opportunity__c;

            if (
                opportunityId != null &&
                contactsByOpportunity.containsKey(opportunityId)
            ) {
                contactsByAsset.put(
                    asset.Id,
                    contactsByOpportunity.get(opportunityId)
                );
            }
        }

        if (entitlementsToInsert.isEmpty()) {
            return;
        }

        insert entitlementsToInsert;

        List<EntitlementContact> entitlementContactsToInsert =
            new List<EntitlementContact>();

        for (Entitlement entitlement : entitlementsToInsert) {

            Set<Id> contactIds =
                contactsByAsset.get(entitlement.AssetId);

            if (contactIds == null || contactIds.isEmpty()) {
                continue;
            }

            for (Id contactId : contactIds) {

                entitlementContactsToInsert.add(
                    new EntitlementContact(
                        EntitlementId = entitlement.Id,
                        ContactId = contactId
                    )
                );
            }
        }

        if (!entitlementContactsToInsert.isEmpty()) {
            insert entitlementContactsToInsert;
        }
    }
}