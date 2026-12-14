/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Publishes Hire_Event__e platform events when new Hiring__c records are created.
 * @see HireEventSubscriberHandler
 */
public with sharing class HiringPlatformEventPublisher {

    /**
     * @description Builds and publishes Hire_Event__e events for newly inserted hirings.
     * @param hirings List of newly created Hiring__c records.
     */
    public static void publishHireEvents(List<Hiring__c> hirings) {
        List<Hire_Event__e> eventsToPublish = new List<Hire_Event__e>();

        for (Hiring__c hiring : hirings) {

            Hire_Event__e hireEvent = new Hire_Event__e();

            hireEvent.Consultant_Id__c =
                String.valueOf(hiring.Consultant__c);

            hireEvent.Employer_Id__c =
                String.valueOf(hiring.Employer__c);

            hireEvent.Position_Id__c =
                String.valueOf(hiring.Position__c);

            hireEvent.Hiring_Record_Id__c =
                String.valueOf(hiring.Id);

            hireEvent.Hire_Date__c =
                hiring.Hire_Date__c;

            eventsToPublish.add(hireEvent);
        }

        if (!eventsToPublish.isEmpty()) {

            List<Database.SaveResult> results =
                EventBus.publish(eventsToPublish);

            for (Integer i = 0; i < results.size(); i++) {

                if (results[i].isSuccess()) {
                    System.debug('Hire event published successfully.');
                } else {
                    for (Database.Error err : results[i].getErrors()) {
                        System.debug(
                            LoggingLevel.ERROR,
                            'Event publishing failed: ' + err.getMessage()
                        );
                    }
                }
            }
        }
    }
}
