/**
 * @author Uddeshya Patidar
 * @Date 2026-12-11
 * @group BackgroundJobs
 * @description Handles Hiring__c trigger events by enqueuing opening reductions and publishing Hire_Event__e.
 */
public with sharing class HiringTriggerHandler {

    /**
     * @description Counts new hires per Position__c, enqueues ReducePositionOpeningsJob, and publishes Hire_Event__e.
     * @param newHirings Newly inserted Hiring__c records.
     */
    public static void handleAfterInsert(List<Hiring__c> newHirings) {
        Map<Id, Integer> hiringCountByPosition = new Map<Id, Integer>();

        for (Hiring__c hiring : newHirings) {
            if (hiring.Position__c != null) {
                Integer current = hiringCountByPosition.containsKey(hiring.Position__c)
                    ? hiringCountByPosition.get(hiring.Position__c)
                    : 0;
                hiringCountByPosition.put(hiring.Position__c, current + 1);
            }
        }

        if (!hiringCountByPosition.isEmpty()) {
            System.enqueueJob(new ReducePositionOpeningsJob(hiringCountByPosition));
        }

        HiringPlatformEventPublisher.publishHireEvents(newHirings);
    }
}
