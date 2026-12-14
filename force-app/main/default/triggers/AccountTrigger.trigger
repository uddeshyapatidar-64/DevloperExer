trigger AccountTrigger on Account (after insert, after update) {
    AccountTriggerHandler.handleAfterSave(Trigger.new, Trigger.oldMap);
}
