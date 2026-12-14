/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group Integration
 * @description Tests for AccountTrigger, AccountTriggerHandler, and PostalCodeLookupJob using HttpCalloutMock.
 */
@IsTest
private class PostalCodeLookupTest {

    private enum MockMode { SUCCESS, SERVER_ERROR, TIMEOUT }

    private class MockPostalCodeApi implements HttpCalloutMock {
        private MockMode mode;

        MockPostalCodeApi(MockMode mode) {
            this.mode = mode;
        }

        public HttpResponse respond(HttpRequest req) {
            Assert.isTrue(
                req.getEndpoint().startsWith('callout:Postal_Code_API/'),
                'Callout must use the Postal_Code_API Named Credential.'
            );

            if (mode == MockMode.TIMEOUT) {
                CalloutException ex = (CalloutException) CalloutException.class.newInstance();
                ex.setMessage('Read timed out');
                throw ex;
            }

            HttpResponse res = new HttpResponse();
            if (mode == MockMode.SERVER_ERROR) {
                res.setStatusCode(500);
                res.setBody('{"error":"Internal Server Error"}');
                return res;
            }

            res.setStatusCode(200);
            res.setBody('{"post code":"90210","places":[{"place name":"Beverly Hills","state":"California","state abbreviation":"CA"}]}');
            return res;
        }
    }

    @IsTest
    static void testLookupPopulatesCityAndStateOnInsert() {
        Test.setMock(HttpCalloutMock.class, new MockPostalCodeApi(MockMode.SUCCESS));

        Account emp = new Account(
            Name = 'Beverly Employer',
            BillingPostalCode = '90210',
            BillingCountry = 'United States'
        );

        Test.startTest();
        insert emp;
        Test.stopTest();

        Account updated = [
            SELECT BillingCity, BillingState, BillingPostalCode
            FROM Account
            WHERE Id = :emp.Id
        ];
        Assert.areEqual('Beverly Hills', updated.BillingCity);
        Assert.areEqual('CA', updated.BillingState);
        Assert.areEqual(0, [SELECT COUNT() FROM Integration_Log__c]);
    }

    @IsTest
    static void testServerErrorLogsFailureAndSavesAccount() {
        Account emp = new Account(Name = 'Error Employer');
        insert emp;

        Test.setMock(HttpCalloutMock.class, new MockPostalCodeApi(MockMode.SERVER_ERROR));

        emp.BillingPostalCode = '99999';
        Test.startTest();
        update emp;
        Test.stopTest();

        Account saved = [SELECT BillingPostalCode, BillingCity FROM Account WHERE Id = :emp.Id];
        Assert.areEqual('99999', saved.BillingPostalCode, 'Account should remain saved despite API error.');
        Assert.isNull(saved.BillingCity);

        List<Integration_Log__c> logs = [
            SELECT Account__c, Postal_Code__c, Status_Code__c, Error_Message__c
            FROM Integration_Log__c
        ];
        Assert.areEqual(1, logs.size());
        Assert.areEqual(emp.Id, logs[0].Account__c);
        Assert.areEqual('99999', logs[0].Postal_Code__c);
        Assert.areEqual(500, logs[0].Status_Code__c);
    }

    @IsTest
    static void testTimeoutLogsFailureAndSavesAccount() {
        Test.setMock(HttpCalloutMock.class, new MockPostalCodeApi(MockMode.TIMEOUT));

        Account emp = new Account(
            Name = 'Timeout Employer',
            BillingPostalCode = '10001'
        );

        Test.startTest();
        insert emp;
        Test.stopTest();

        Account saved = [SELECT BillingPostalCode, BillingCity FROM Account WHERE Id = :emp.Id];
        Assert.areEqual('10001', saved.BillingPostalCode, 'Account should remain saved despite timeout.');
        Assert.isNull(saved.BillingCity);

        List<Integration_Log__c> logs = [
            SELECT Account__c, Postal_Code__c, Status_Code__c, Error_Message__c
            FROM Integration_Log__c
        ];
        Assert.areEqual(1, logs.size());
        Assert.areEqual(emp.Id, logs[0].Account__c);
        Assert.isNull(logs[0].Status_Code__c);
        Assert.isTrue(logs[0].Error_Message__c.contains('Read timed out'));
    }
}
