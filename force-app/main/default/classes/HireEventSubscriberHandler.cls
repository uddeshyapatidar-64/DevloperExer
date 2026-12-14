/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Subscriber handler that saves Hire_History__c records from incoming Hire_Event__e events.
 */
public without sharing class HireEventSubscriberHandler {

    /**
     * @description Inserts Hire_History__c records for valid Hire_Event__e messages.
     * @param events Delivered Hire_Event__e platform events.
     */
    public static void handleEvents(List<Hire_Event__e> events) {
        List<Hire_History__c> historyRecords = new List<Hire_History__c>();

        for (Hire_Event__e hireEvent : events) {
            if (String.isBlank(hireEvent.Consultant_Id__c) || String.isBlank(hireEvent.Employer_Id__c)) {
                continue;
            }

            Hire_History__c history = new Hire_History__c();
            history.Consultant__c = Id.valueOf(hireEvent.Consultant_Id__c);
            history.Employer__c = Id.valueOf(hireEvent.Employer_Id__c);
            history.Position__c = String.isNotBlank(hireEvent.Position_Id__c)
                ? Id.valueOf(hireEvent.Position_Id__c)
                : null;
            history.Hire_Date__c = hireEvent.Hire_Date__c;
            history.Hiring_Record_Id__c = hireEvent.Hiring_Record_Id__c;
            historyRecords.add(history);
        }

        if (!historyRecords.isEmpty()) {
            Database.insert(historyRecords, false);
        }
    }
}
