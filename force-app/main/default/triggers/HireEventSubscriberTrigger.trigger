trigger HireEventSubscriberTrigger on Hire_Event__e (after insert) {
    HireEventSubscriberHandler.handleEvents(
        Trigger.new
    );
}