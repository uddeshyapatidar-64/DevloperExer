/**
 * @author Uddeshya Patidar
 * @date 2026-11-28
 *
 * @group General
 *
 * @description Tests ContactDomain primary Contact validation
 *              for single and bulk database operations.
 *
 * @see ContactDomain
 * @see ContactTriggerHandler
 */
@isTest
private class ContactDomainTest {

    /**
     * @description Verifies that an existing primary Contact
     *              is replaced by a newly inserted primary Contact.
     *
     * @return void
     */
    @isTest
    static void testReplaceExistingPrimaryContact() {

        Account employer = new Account(Name = 'ABC Technologies');
        insert employer;

        Contact existingPrimary = new Contact(
            LastName = 'Gunwant',
            AccountId = employer.Id,
            Is_Primary__c = true
        );
        insert existingPrimary;

        Contact newPrimary = new Contact(
            LastName = 'Yashika',
            AccountId = employer.Id,
            Is_Primary__c = true
        );

        Test.startTest();

        insert newPrimary;

        Test.stopTest();

        List<Contact> primaryContacts = [
            SELECT Id, LastName, Is_Primary__c
            FROM Contact
            WHERE AccountId = :employer.Id
            AND Is_Primary__c = true
        ];

        System.assertEquals(
            1,
            primaryContacts.size(),
            'Exactly one primary Contact should exist.'
        );

        System.assertEquals(
            newPrimary.Id,
            primaryContacts[0].Id,
            'The newly inserted Contact should become primary.'
        );

        Contact oldPrimary = [
            SELECT Is_Primary__c
            FROM Contact
            WHERE Id = :existingPrimary.Id
        ];

        System.assertEquals(
            false,
            oldPrimary.Is_Primary__c,
            'The existing primary Contact should be demoted.'
        );
    }

    /**
     * @description Verifies that only the last incoming primary
     *              Contact remains primary when multiple Contacts
     *              for the same Account are inserted in bulk.
     *
     * @return void
     */
    @isTest
    static void testLastPrimaryContactInBulkInsert() {

        Account employer = new Account(Name = 'XYZ Technologies');
        insert employer;

        List<Contact> contacts = new List<Contact>{

            new Contact(
                LastName = 'Lakshya',
                AccountId = employer.Id,
                Is_Primary__c = true
            ),

            new Contact(
                LastName = 'Garvit',
                AccountId = employer.Id,
                Is_Primary__c = true
            ),

            new Contact(
                LastName = 'Yashika',
                AccountId = employer.Id,
                Is_Primary__c = true
            )
        };

        Test.startTest();

        insert contacts;

        Test.stopTest();

        Set<Id> contactIds = new Map<Id, Contact>(contacts).keySet();

        Map<Id, Contact> savedContactsMap = new Map<Id, Contact>([
            SELECT Id, LastName, Is_Primary__c
            FROM Contact
            WHERE Id IN :contactIds
        ]);

        System.assertEquals(
            3,
            savedContactsMap.size(),
            'All Contacts should be inserted.'
        );

        System.assertEquals(
            false,
            savedContactsMap.get(contacts[0].Id).Is_Primary__c,
            'First Contact should be demoted.'
        );

        System.assertEquals(
            false,
            savedContactsMap.get(contacts[1].Id).Is_Primary__c,
            'Second Contact should be demoted.'
        );

        System.assertEquals(
            true,
            savedContactsMap.get(contacts[2].Id).Is_Primary__c,
            'Last Contact should remain primary.'
        );
    }

    /**
     * @description Verifies that an existing primary Contact
     *              can be replaced when another Contact is promoted.
     *
     * @return void
     */
    @isTest
    static void testReplacePrimaryContactInBulkUpdate() {

        Account employer = new Account(Name = 'PQR Technologies');
        insert employer;

        Contact existingPrimary = new Contact(
            LastName = 'Anjali',
            AccountId = employer.Id,
            Is_Primary__c = true
        );

        Contact secondary = new Contact(
            LastName = 'Uddeshya',
            AccountId = employer.Id,
            Is_Primary__c = false
        );

        insert new List<Contact>{
            existingPrimary,
            secondary
        };

        Contact removePrimary = new Contact(
            Id = existingPrimary.Id,
            Is_Primary__c = false
        );

        Contact promoteSecondary = new Contact(
            Id = secondary.Id,
            Is_Primary__c = true
        );

        Test.startTest();

        update new List<Contact>{
            removePrimary,
            promoteSecondary
        };

        Test.stopTest();

        List<Contact> updatedContacts = [
            SELECT Id, Is_Primary__c
            FROM Contact
            WHERE AccountId = :employer.Id
            AND Is_Primary__c = true
        ];

        System.assertEquals(
            1,
            updatedContacts.size(),
            'Exactly one primary Contact should remain.'
        );

        System.assertEquals(
            secondary.Id,
            updatedContacts[0].Id,
            'The promoted Contact should become primary.'
        );
    }

    /**
     * @description Verifies that different Accounts can each
     *              have their own primary Contact in one bulk insert.
     *
     * @return void
     */
    @isTest
    static void testPrimaryContactsForDifferentAccounts() {

        Account employerOne = new Account(Name = 'Employer One');
        Account employerTwo = new Account(Name = 'Employer Two');

        insert new List<Account>{
            employerOne,
            employerTwo
        };

        List<Contact> contacts = new List<Contact>{

            new Contact(
                LastName = 'Gaurav',
                AccountId = employerOne.Id,
                Is_Primary__c = true
            ),

            new Contact(
                LastName = 'Anirudh',
                AccountId = employerTwo.Id,
                Is_Primary__c = true
            )
        };

        Test.startTest();

        insert contacts;

        Test.stopTest();

        List<Contact> primaryContacts = [
            SELECT Id, AccountId, Is_Primary__c
            FROM Contact
            WHERE AccountId IN :new Set<Id>{
                employerOne.Id,
                employerTwo.Id
            }
            AND Is_Primary__c = true
        ];

        System.assertEquals(
            2,
            primaryContacts.size(),
            'Each Account should have one primary Contact.'
        );

        Set<Id> primaryAccountIds = new Set<Id>();

        for (Contact con : primaryContacts) {
            primaryAccountIds.add(con.AccountId);
        }

        System.assertEquals(
            2,
            primaryAccountIds.size(),
            'Both Accounts should have their own primary Contact.'
        );
    }
}