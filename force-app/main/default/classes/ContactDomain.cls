/**
 * @author Uddeshya Patidar
 * @date 2026-11-28
 *
 * @group General
 *
 * @description Contains Contact business rules.
 *              Ensures that an Account has only one primary Contact.
 *
 * @see ContactTrigger
 * @see ContactTriggerHandler
 */
public without sharing class ContactDomain {

    /**
     * @description Ensures that only the last incoming primary Contact
     *              remains primary for each Account. Earlier incoming
     *              primary Contacts are rejected with an error.
     *
     * @param contacts List of incoming Contact records.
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
                    con.addError(
                        'Only one primary Contact can exist for an Account. Only the last primary Contact will be accepted.'
                    );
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
}