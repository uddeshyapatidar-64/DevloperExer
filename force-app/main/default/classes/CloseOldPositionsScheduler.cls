/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Nightly scheduler that launches CloseOldPositionsBatch.
 * @see CloseOldPositionsBatch
 */
public with sharing class CloseOldPositionsScheduler
    implements Schedulable {

    /**
     * @description Executes CloseOldPositionsBatch with a batch size of 200.
     * @param sc Schedulable execution context.
     */
    public void execute(SchedulableContext sc) {

        Database.executeBatch(
            new CloseOldPositionsBatch(),
            200
        );
    }
}
