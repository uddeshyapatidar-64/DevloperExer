/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group BackgroundJobs
 * @description Tests for HiringPlatformEventPublisher, HireEventSubscriberTrigger, and HireEventSubscriberHandler.
 */
@IsTest
private class HireEventTest {

    @IsTest
    static void testHireEventCreatesHireHistoryWithAndWithoutPosition() {
        Account emp = new Account(Name = 'Omega Labs');
        insert emp;

        Consultant__c con = new Consultant__c(
            First_Name__c = 'Maya',
            Last_Name__c = 'Rao',
            DOB__c = Date.today().addYears(-29)
        );
        insert con;

        Position__c pos = new Position__c(
            Employer__c = emp.Id,
            Status__c = 'Open',
            Openings__c = 2
        );
        insert pos;

        Date hireDate = Date.today().addDays(-1);
        Hiring__c withPos = new Hiring__c(
            Consultant__c = con.Id,
            Employer__c = emp.Id,
            Position__c = pos.Id,
            Hire_Date__c = hireDate
        );
        Hiring__c withoutPos = new Hiring__c(
            Consultant__c = con.Id,
            Employer__c = emp.Id,
            Position__c = null,
            Hire_Date__c = hireDate
        );

        Test.startTest();
        insert new List<Hiring__c>{ withPos, withoutPos };
        Test.stopTest();

        List<Hire_History__c> histories = [
            SELECT Consultant__c, Employer__c, Position__c, Hire_Date__c, Hiring_Record_Id__c
            FROM Hire_History__c
            ORDER BY Position__c NULLS LAST
        ];

        Assert.areEqual(2, histories.size(), 'Subscriber should create one Hire_History__c per hire event.');

        Map<String, Hire_History__c> byHiringId = new Map<String, Hire_History__c>();
        for (Hire_History__c hh : histories) {
            byHiringId.put(hh.Hiring_Record_Id__c, hh);
        }

        Hire_History__c h1 = byHiringId.get(String.valueOf(withPos.Id));
        Assert.isNotNull(h1, 'History for hiring with position should exist.');
        Assert.areEqual(con.Id, h1.Consultant__c);
        Assert.areEqual(emp.Id, h1.Employer__c);
        Assert.areEqual(pos.Id, h1.Position__c);
        Assert.areEqual(hireDate, h1.Hire_Date__c);

        Hire_History__c h2 = byHiringId.get(String.valueOf(withoutPos.Id));
        Assert.isNotNull(h2, 'History for hiring without position should exist.');
        Assert.areEqual(con.Id, h2.Consultant__c);
        Assert.areEqual(emp.Id, h2.Employer__c);
        Assert.isNull(h2.Position__c);
    }
}
