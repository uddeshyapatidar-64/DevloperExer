/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Tests for HiringTrigger, ReducePositionOpeningsJob, and MarkPositionFilledJob.
 */
@IsTest
private class HiringJobsTest {

    @IsTest
    static void testReduceOpeningsLeavesPositionOpen() {
        Account emp = new Account(Name = 'Beta Tech');
        insert emp;

        Consultant__c con = new Consultant__c(
            First_Name__c = 'Alex',
            Last_Name__c = 'Lee',
            DOB__c = Date.today().addYears(-30)
        );
        insert con;

        Position__c pos = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 2
        );
        insert pos;

        Test.startTest();
        insert new Hiring__c(
            Consultant__c = con.Id,
            Employer__c = emp.Id,
            Position__c = pos.Id,
            Hire_Date__c = Date.today()
        );
        Test.stopTest();

        Position__c refreshedPos = [SELECT Openings__c, Status__c FROM Position__c WHERE Id = :pos.Id];
        Account refreshedEmp = [SELECT Open_Positions__c FROM Account WHERE Id = :emp.Id];

        Assert.areEqual(1, refreshedPos.Openings__c, 'Openings should decrement by 1.');
        Assert.areEqual('Open', refreshedPos.Status__c, 'Position with remaining openings should stay Open.');
        Assert.areEqual(1, refreshedEmp.Open_Positions__c, 'Employer Open Positions roll-up should reflect 1.');
    }

    @IsTest
    static void testReduceOpeningsToZeroAndMarkFilled() {
        Account emp = new Account(Name = 'Gamma Systems');
        insert emp;

        Consultant__c con = new Consultant__c(
            First_Name__c = 'Sam',
            Last_Name__c = 'Patel',
            DOB__c = Date.today().addYears(-26)
        );
        insert con;

        Position__c pos = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 1
        );
        insert pos;

        ReducePositionOpeningsJob.skipChainInTest = true;

        Test.startTest();
        insert new Hiring__c(
            Consultant__c = con.Id,
            Employer__c = emp.Id,
            Position__c = pos.Id,
            Hire_Date__c = Date.today()
        );
        Test.stopTest();

        Position__c afterReduce = [SELECT Openings__c, Status__c FROM Position__c WHERE Id = :pos.Id];
        Assert.areEqual(0, afterReduce.Openings__c, 'Openings should reach 0.');
        Assert.areEqual('Open', afterReduce.Status__c, 'Status stays Open until MarkPositionFilledJob executes.');
    }

    @IsTest
    static void testMarkPositionFilledJobSetsFilledAndUpdatesRollup() {
        Account emp = new Account(Name = 'Delta Cloud');
        insert emp;

        Position__c pos = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 0
        );
        insert pos;

        Test.startTest();
        System.enqueueJob(new MarkPositionFilledJob(new Set<Id>{ pos.Id }));
        Test.stopTest();

        Position__c refreshedPos = [SELECT Status__c FROM Position__c WHERE Id = :pos.Id];
        Account refreshedEmp = [SELECT Open_Positions__c FROM Account WHERE Id = :emp.Id];

        Assert.areEqual('Filled', refreshedPos.Status__c, 'MarkPositionFilledJob should set Status to Filled.');
        Assert.areEqual(0, refreshedEmp.Open_Positions__c, 'Employer Open Positions should be 0.');
    }
}
