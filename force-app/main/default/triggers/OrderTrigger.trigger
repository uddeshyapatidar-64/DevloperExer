/**
 * @author Uddeshya
 * @date 2026-11-29
 *
 * @group General
 *
 * @description Entry point for Order trigger events.
 *              Delegates after update processing to OrderTriggerHandler.
 *
 * @see OrderTriggerHandler
 */
trigger OrderTrigger on Order (after update) {
    OrderTriggerHandler.handleAfterUpdate(
        Trigger.new,
        Trigger.oldMap
    );
}