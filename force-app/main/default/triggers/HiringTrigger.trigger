trigger HiringTrigger on Hiring__c (after insert) {
    HiringTriggerHandler.handleAfterInsert(Trigger.new);
}
