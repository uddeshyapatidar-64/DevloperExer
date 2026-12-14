/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Nightly batch job that closes Open positions with no hiring in the last 90 days.
 */
public without sharing class CloseOldPositionsBatch implements Database.Batchable<SObject> {

    /**
     * @description Queries Open positions that have no Hiring__c within the last 90 days.
     * @param bc Batchable execution context.
     * @return Database.QueryLocator Query locator for stale Open positions.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {

        Date todayDate = Date.today();
        Date ninetyDaysAgo = todayDate.addDays(-90);

        return Database.getQueryLocator([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Status__c = 'Open'
            AND Id NOT IN (
                SELECT Position__c
                FROM Hiring__c
                WHERE Position__c != null
                AND Hire_Date__c >= :ninetyDaysAgo
                AND Hire_Date__c <= :todayDate
            )
        ]);
    }

    /**
     * @description Sets Status__c to Closed for each batch scope of stale positions.
     * @param bc Batchable execution context.
     * @param scope Batch chunk of Position__c records to close.
     */
    public void execute(
        Database.BatchableContext bc,
        List<SObject> scope
    ) {
        List<Position__c> positions = (List<Position__c>) scope;
        for (Position__c position : positions) {
            position.Status__c = 'Closed';
        }

        Database.update(positions, false);
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Old positions batch completed.');
    }
}
