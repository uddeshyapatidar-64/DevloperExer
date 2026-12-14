/**
 * @author Uddeshya Patidar
 * @Date 2026-12-11
 * @group BackgroundJobs
 * @description Queueable job to mark positions as Filled when Openings__c reaches 0.
 */
/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Queueable job that marks Open positions with 0 openings as Filled.
 * @see ReducePositionOpeningsJob
 */
public without sharing class MarkPositionFilledJob implements Queueable {

    private Set<Id> positionIds;

    public MarkPositionFilledJob(Set<Id> positionIds) {
        this.positionIds = positionIds;
    }

    /**
     * @description Updates matching Open positions with 0 openings to Status__c = Filled.
     * @param context Queueable execution context.
     */
    public void execute(QueueableContext context) {

        List<Position__c> positionsToUpdate = [
            SELECT Id, Openings__c, Status__c
            FROM Position__c
            WHERE Id IN :positionIds
            AND Status__c = 'Open'
            AND Openings__c = 0
        ];

        for (Position__c position : positionsToUpdate) {
            position.Status__c = 'Filled';
        }

        if (!positionsToUpdate.isEmpty()) {
            Database.update(positionsToUpdate, false);
        }
    }
}
