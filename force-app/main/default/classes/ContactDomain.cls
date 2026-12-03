/**
 * @author Uddeshya Patidar
 * @date 2026-11-28
 *
 * @group General
 *
 * @description Contains Contact business rules and validations.
 *              Ensures that an Account has at most one primary Contact.
 *
 * @see ContactTrigger
 * @see ContactTriggerHandler
 */
public without sharing class ContactDomain {

    /**
     * @description Validates that an Account does not have more than
     *              one primary Contact. Handles both existing records
     *              and multiple incoming Contacts in bulk operations.
     *
     * @param contacts List of incoming Contact records to validate.
     *
     * @return void
     *
     * @example
     * ContactDomain.validatePrimaryContact(Trigger.new);
     *
     * @see ContactTriggerHandler
     */
    public static void validatePrimaryContact(List<Contact> contacts) {

        Map<Id, Integer> lastPrimaryIndexByAccount = new Map<Id, Integer>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> incomingContactIds = new Set<Id>();

        for (Integer i = 0; i < contacts.size(); i++) {

            Contact con = contacts[i];

            if (con.Id != null) {
                incomingContactIds.add(con.Id);
            }

            if (con.AccountId != null && con.Is_Primary__c == true) {

                accountIds.add(con.AccountId);
                lastPrimaryIndexByAccount.put(con.AccountId, i);
            }
        }

        if (accountIds.isEmpty()) {
            return;
        }

        for (Integer i = 0; i < contacts.size(); i++) {

            Contact con = contacts[i];

            if (con.AccountId != null &&
                con.Is_Primary__c == true &&
                lastPrimaryIndexByAccount.containsKey(con.AccountId)) {

                if (lastPrimaryIndexByAccount.get(con.AccountId) != i) {
                    con.Is_Primary__c = false;
                }
            }
        }

        List<Contact> existingPrimaryContacts = [
            SELECT Id, AccountId, Is_Primary__c
            FROM Contact
            WHERE AccountId IN :accountIds
            AND Is_Primary__c = true
            AND Id NOT IN :incomingContactIds
        ];

        for (Contact existingContact : existingPrimaryContacts) {
            existingContact.Is_Primary__c = false;
        }

        if (!existingPrimaryContacts.isEmpty()) {
            update existingPrimaryContacts;
        }
    }

    /**
     * @description Synchronizes the Account's Primary Contact Email
     *              with the Email of its primary Contact.
     *              Clears the Account field when no primary Contact exists.
     *
     *              Handles Contact insertion, updates, deletion,
     *              undelete, and reparenting in bulk.
     *
     * @param newContacts The new versions of Contact records.
     * @param oldContacts The previous versions of Contact records.
     * @return void
     *
     * @example
     * ContactDomain.synchronizePrimaryContactEmail(
     *     Trigger.new,
     *     Trigger.old
     * );
     *
     * @see ContactTriggerHandler
     */
    public static void synchronizePrimaryContactEmail(List<Contact> newContacts,
        List<Contact> oldContacts
    ) {
        Set<Id> affectedAccountIds = new Set<Id>();
        if (newContacts != null) {
            for (Contact con : newContacts) {
                if (con.AccountId != null) {
                    affectedAccountIds.add(con.AccountId);
                }
            }
        }
    
        if (oldContacts != null) {
            for (Contact con : oldContacts) {
                if (con.AccountId != null) {
                    affectedAccountIds.add(con.AccountId);
                }
            }
        }
    
        if (affectedAccountIds.isEmpty()) {
            return;
        }
    
        Map<Id, String> primaryEmailByAccount = new Map<Id, String>();
    
        for (Contact con : [SELECT Id, AccountId, Email FROM Contact WHERE AccountId IN :affectedAccountIds AND Is_Primary__c = true ORDER BY CreatedDate ASC, Id ASC]) {

            if (!primaryEmailByAccount.containsKey(con.AccountId)) {
                primaryEmailByAccount.put(con.AccountId, con.Email);
            }
        }
        
        List<Account> accountsToUpdate = new List<Account>();
    
        for (Account acc : [SELECT Id, Primary_Contact_Email__c FROM Account WHERE Id IN :affectedAccountIds]) {
            String expectedEmail = primaryEmailByAccount.get(acc.Id);
    
            if (acc.Primary_Contact_Email__c != expectedEmail) {
                accountsToUpdate.add(new Account(Id = acc.Id, Primary_Contact_Email__c = expectedEmail));
            }
        }
 
        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }
}