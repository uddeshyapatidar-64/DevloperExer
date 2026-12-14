/**
 * @author Uddeshya Patidar
 * @Date 2026-12-11
 * @group BackgroundJobs
 * @description Queueable job that decrements Openings__c on Open positions when hirings are created,
 *              and chains MarkPositionFilledJob when Openings__c reaches 0.
 */
public without sharing class ReducePositionOpeningsJob implements Queueable {

    @TestVisible
    private static Boolean skipChainInTest = false;

    private Map<Id, Integer> hiringCountByPosition;

    public ReducePositionOpeningsJob(Map<Id, Integer> hiringCountByPosition) {
        this.hiringCountByPosition = hiringCountByPosition;
    }

    /**
     * @description Reduces Openings__c on Open positions and chains MarkPositionFilledJob for zero-opening positions.
     * @param context Queueable execution context.
     */
    public void execute(QueueableContext context) {
        List<Position__c> positions = [
            SELECT Id, Openings__c, Status__c
            FROM Position__c
            WHERE Id IN :hiringCountByPosition.keySet()
            AND Status__c = 'Open'
            FOR UPDATE
        ];

        List<Position__c> positionsToUpdate = new List<Position__c>();
        Set<Id> filledPositionIds = new Set<Id>();

        for (Position__c position : positions) {
            Integer hiringCount = hiringCountByPosition.get(position.Id);
            Decimal currentOpenings = position.Openings__c == null ? 0 : position.Openings__c;
            Decimal remainingOpenings = Math.max(0, currentOpenings - hiringCount);

            position.Openings__c = remainingOpenings;
            positionsToUpdate.add(position);

            if (remainingOpenings == 0) {
                filledPositionIds.add(position.Id);
            }
        }

        if (!positionsToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(positionsToUpdate, false);
            Set<Id> successfullyUpdatedIds = new Set<Id>();

            for (Integer i = 0; i < results.size(); i++) {
                if (results[i].isSuccess() && filledPositionIds.contains(positionsToUpdate[i].Id)) {
                    successfullyUpdatedIds.add(positionsToUpdate[i].Id);
                }
            }

            if (!successfullyUpdatedIds.isEmpty() && !(Test.isRunningTest() && skipChainInTest)) {
                System.enqueueJob(new MarkPositionFilledJob(successfullyUpdatedIds));
            }
        }
    }
}
