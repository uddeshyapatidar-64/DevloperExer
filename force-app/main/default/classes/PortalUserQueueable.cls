/**
 * @author Uddeshya Patidar
 * @date 2026-11-30
 *
 * @group Order Management
 *
 * @description Asynchronously creates or activates Salesforce Experience Cloud
 *              Users for Primary Support Contacts when an Order is shipped.
 *              Handles existing User checks and provisions new Employer Portal
 *              users with the appropriate profile and login settings.
 *
 * @see PortalUserService
 * @see OrderDomain
 */
public with sharing class PortalUserQueueable implements Queueable {

    private Set<Id> contactIds;

    public PortalUserQueueable(Set<Id> contactIds) {
        this.contactIds = contactIds;
    }
    
    public void execute(QueueableContext context) {

        if (contactIds == null || contactIds.isEmpty()) {
            return;
        }

        List<Profile> profiles = [
            SELECT Id, Name, UserLicense.Name
            FROM Profile
            WHERE Name = 'Customer Community Login User'
            LIMIT 1
        ];

        if (profiles.isEmpty()) {
            throw new PortalUserException(
                'Customer Community Login User profile was not found.'
            );
        }

        Profile portalProfile = profiles[0];

        
        List<Contact> contacts = [
            SELECT Id, FirstName, LastName, Email, AccountId
            FROM Contact
            WHERE Id IN :contactIds
        ];

        Map<Id, User> existingUsersByContactId = new Map<Id, User>();

        for (User existingUser : [
            SELECT Id, ContactId, IsActive
            FROM User
            WHERE ContactId IN :contactIds
        ]) {
            existingUsersByContactId.put(
                existingUser.ContactId,
                existingUser
            );
        }

        List<User> usersToInsert = new List<User>();
        List<User> usersToActivate = new List<User>();

        for (Contact contactRecord : contacts) {

            User existingUser = existingUsersByContactId.get(
                contactRecord.Id
            );

            if (existingUser != null) {

                if (!existingUser.IsActive) {
                    existingUser.IsActive = true;
                    usersToActivate.add(existingUser);
                }

                continue;
            }

            if (String.isBlank(contactRecord.Email)) {
                continue;
            }

            User newUser = new User();

            newUser.FirstName = contactRecord.FirstName;
            newUser.LastName = contactRecord.LastName;
            newUser.Email = contactRecord.Email;

            newUser.Username = generateUsername(contactRecord);
            newUser.Alias = generateAlias(contactRecord);
            newUser.CommunityNickname =
                generateCommunityNickname(contactRecord);

            newUser.ContactId = contactRecord.Id;
            newUser.ProfileId = portalProfile.Id;

            newUser.IsActive = true;

            newUser.TimeZoneSidKey = UserInfo.getTimeZone().getID();
            newUser.LocaleSidKey = UserInfo.getLocale();
            newUser.EmailEncodingKey = 'UTF-8';
            newUser.LanguageLocaleKey = UserInfo.getLanguage();

            usersToInsert.add(newUser);
        }

        if (!usersToActivate.isEmpty()) {
            update usersToActivate;
        }

        if (!usersToInsert.isEmpty()) {

            Database.DMLOptions dmlOptions =
                new Database.DMLOptions();

            dmlOptions.EmailHeader.triggerUserEmail = false;

            Database.insert(usersToInsert, dmlOptions);
        }
    }

    /**
     * Generates a globally unique username using the Contact ID.
     */
    private static String generateUsername(Contact contactRecord) {

        String email = contactRecord.Email.trim();
        Integer atPosition = email.lastIndexOf('@');

        String localPart = email.substring(0, atPosition);
        String domain = email.substring(atPosition + 1);

        return localPart + '.' +
            String.valueOf(contactRecord.Id) + '@' + domain;
    }

    /**
     * Generates an Alias with a maximum of 8 characters.
     */
    private static String generateAlias(Contact contactRecord) {

        String firstName = String.isBlank(contactRecord.FirstName)
            ? ''
            : contactRecord.FirstName;

        String lastName = contactRecord.LastName;

        String aliasValue = firstName + lastName;

        if (aliasValue.length() > 8) {
            aliasValue = aliasValue.substring(0, 8);
        }

        return aliasValue;
    }

    /**
     * Generates a unique Community Nickname.
     */
    private static String generateCommunityNickname(
        Contact contactRecord
    ) {

        String firstName = String.isBlank(contactRecord.FirstName)
            ? ''
            : contactRecord.FirstName;

        String nickname = firstName + contactRecord.LastName;

        nickname = nickname.replaceAll('[^a-zA-Z0-9]', '');

        return nickname + String.valueOf(contactRecord.Id).right(6);
    }

    public class PortalUserException extends Exception {}
}