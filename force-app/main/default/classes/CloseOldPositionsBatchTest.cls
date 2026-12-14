/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Tests for CloseOldPositionsBatch and CloseOldPositionsScheduler.
 */
@IsTest
private class CloseOldPositionsBatchTest {

    @IsTest
    static void testCloseOldPositionsBatch() {
        Account emp = new Account(Name = 'Acme Corp');
        insert emp;

        Consultant__c con = new Consultant__c(
            First_Name__c = 'Jane',
            Last_Name__c = 'Doe',
            DOB__c = Date.today().addYears(-28)
        );
        insert con;

        Position__c staleWithOldHire = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 1
        );
        Position__c staleNoHire = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 1
        );
        Position__c activeRecentHire = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 2
        );
        insert new List<Position__c>{ staleWithOldHire, staleNoHire, activeRecentHire };

        ReducePositionOpeningsJob.skipChainInTest = true;
        insert new List<Hiring__c>{
            new Hiring__c(
                Consultant__c = con.Id,
                Employer__c = emp.Id,
                Position__c = staleWithOldHire.Id,
                Hire_Date__c = Date.today().addDays(-95)
            ),
            new Hiring__c(
                Consultant__c = con.Id,
                Employer__c = emp.Id,
                Position__c = activeRecentHire.Id,
                Hire_Date__c = Date.today().addDays(-10)
            ),
            new Hiring__c(
                Consultant__c = con.Id,
                Employer__c = emp.Id,
                Position__c = null,
                Hire_Date__c = Date.today().addDays(-5)
            )
        };

        Test.startTest();
        Database.executeBatch(new CloseOldPositionsBatch(), 200);
        Test.stopTest();

        Map<Id, Position__c> updated = new Map<Id, Position__c>([
            SELECT Id, Status__c
            FROM Position__c
            WHERE Id IN :new Set<Id>{ staleWithOldHire.Id, staleNoHire.Id, activeRecentHire.Id }
        ]);

        Assert.areEqual('Closed', updated.get(staleWithOldHire.Id).Status__c, 'Position with >90d old hire should close.');
        Assert.areEqual('Closed', updated.get(staleNoHire.Id).Status__c, 'Position with no hires should close.');
        Assert.areEqual('Open', updated.get(activeRecentHire.Id).Status__c, 'Position with recent hire should stay Open.');
    }

    @IsTest
    static void testSchedulerSchedulesBatch() {
        Test.startTest();
        String jobId = System.schedule('Test Close Old Positions', '0 0 2 * * ?', new CloseOldPositionsScheduler());
        Test.stopTest();

        CronTrigger ct = [
            SELECT Id, CronExpression, State
            FROM CronTrigger
            WHERE Id = :jobId
        ];
        Assert.areEqual('0 0 2 * * ?', ct.CronExpression);
    }
}
