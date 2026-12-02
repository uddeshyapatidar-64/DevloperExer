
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
    }

    /**
     * @description Verifies that only the last incoming primary
     *              Contact is inserted for the same Account.
     *
     * @return void
     */
    @isTest
    static void testOnlyLastPrimaryContactInsertedInBulk() {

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

        Database.SaveResult[] results =
            Database.insert(contacts, false);

        Test.stopTest();

        System.assertEquals(3, results.size());

        // Earlier primary Contacts should be rejected.
        System.assertEquals(
            false,
            results[0].isSuccess(),
            'First primary Contact should be rejected.'
        );

        System.assertEquals(
            false,
            results[1].isSuccess(),
            'Second primary Contact should be rejected.'
        );

        // Last primary Contact should be inserted.
        System.assertEquals(
            true,
            results[2].isSuccess(),
            'Last primary Contact should be inserted.'
        );

        // Verify error message.
        System.assert(
            results[0].getErrors()[0].getMessage().contains(
                'Only one primary Contact can exist for an Account'
            ),
            'Expected primary Contact validation error.'
        );

        System.assert(
            results[1].getErrors()[0].getMessage().contains(
                'Only one primary Contact can exist for an Account'
            ),
            'Expected primary Contact validation error.'
        );

        // Verify database state.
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
            contacts[2].Id,
            primaryContacts[0].Id,
            'The last incoming Contact should be primary.'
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

        Database.SaveResult[] results =
            Database.insert(contacts, false);

        Test.stopTest();

        System.assertEquals(true, results[0].isSuccess());
        System.assertEquals(true, results[1].isSuccess());

        System.assertEquals(
            2,
            [
                SELECT COUNT()
                FROM Contact
                WHERE AccountId IN :new Set<Id>{
                    employerOne.Id,
                    employerTwo.Id
                }
                AND Is_Primary__c = true
            ],
            'Each Account should have exactly one primary Contact.'
        );
    }
}
