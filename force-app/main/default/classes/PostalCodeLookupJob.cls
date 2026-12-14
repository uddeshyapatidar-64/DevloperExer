/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group Integration
 * @description Queueable job that resolves BillingCity and BillingState from the Postal_Code_API
 *              Named Credential when an employer's BillingPostalCode changes, and logs failures.
 * @see AccountTriggerHandler
 */
public without sharing class PostalCodeLookupJob implements Queueable, Database.AllowsCallouts {

    private static final Map<String, String> COUNTRY_CODES = new Map<String, String>{
        'united states' => 'us',
        'usa' => 'us',
        'us' => 'us',
        'india' => 'in',
        'ind' => 'in',
        'in' => 'in',
        'canada' => 'ca',
        'ca' => 'ca',
        'united kingdom' => 'gb',
        'uk' => 'gb',
        'gb' => 'gb'
    };

    private Set<Id> accountIds;

    public PostalCodeLookupJob(Set<Id> accountIds) {
        this.accountIds = accountIds;
    }

    /**
     * @description Performs HTTP GET callouts via callout:Postal_Code_API and updates Accounts or logs failures.
     * @param context Queueable execution context.
     */
    public void execute(QueueableContext context) {
        List<Account> accounts = [
            SELECT Id, BillingPostalCode, BillingCountry, BillingCity, BillingState
            FROM Account
            WHERE Id IN :accountIds
        ];

        List<Account> accountsToUpdate = new List<Account>();
        List<Integration_Log__c> logs = new List<Integration_Log__c>();
        Http http = new Http();

        for (Account acc : accounts) {
            if (String.isBlank(acc.BillingPostalCode)) {
                continue;
            }

            try {
                String countryCode = resolveCountryCode(acc.BillingCountry);
                String encodedZip = EncodingUtil.urlEncode(acc.BillingPostalCode.trim(), 'UTF-8');

                HttpRequest req = new HttpRequest();
                req.setEndpoint('callout:Postal_Code_API/' + countryCode + '/' + encodedZip);
                req.setMethod('GET');
                req.setTimeout(10000);

                HttpResponse res = http.send(req);
                if (res.getStatusCode() == 200) {
                    if (applyLocationFromJson(acc, res.getBody())) {
                        accountsToUpdate.add(acc);
                    } else {
                        logs.add(buildLog(acc, 200, 'No places found in response for postal code.'));
                    }
                } else {
                    logs.add(buildLog(acc, res.getStatusCode(), 'HTTP ' + res.getStatusCode() + ': ' + res.getBody()));
                }
            } catch (Exception ex) {
                logs.add(buildLog(acc, null, ex.getMessage()));
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            AccountTriggerHandler.isUpdatingFromLookup = true;
            try {
                Database.update(accountsToUpdate, false);
            } finally {
                AccountTriggerHandler.isUpdatingFromLookup = false;
            }
        }

        if (!logs.isEmpty()) {
            Database.insert(logs, false);
        }
    }

    private static Boolean applyLocationFromJson(Account acc, String jsonBody) {
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
        List<Object> places = (List<Object>) parsed.get('places');
        if (places == null || places.isEmpty()) {
            return false;
        }

        Map<String, Object> firstPlace = (Map<String, Object>) places[0];
        String city = (String) firstPlace.get('place name');
        String stateAbbr = (String) firstPlace.get('state abbreviation');
        String stateName = (String) firstPlace.get('state');

        acc.BillingCity = city;
        acc.BillingState = String.isNotBlank(stateAbbr) ? stateAbbr : stateName;
        return true;
    }

    private static String resolveCountryCode(String billingCountry) {
        if (String.isBlank(billingCountry)) {
            return 'us';
        }
        String normalized = billingCountry.trim().toLowerCase();
        if (COUNTRY_CODES.containsKey(normalized)) {
            return COUNTRY_CODES.get(normalized);
        }
        return normalized.length() == 2 ? normalized : 'us';
    }

    private static Integration_Log__c buildLog(Account acc, Integer statusCode, String message) {
        return new Integration_Log__c(
            Account__c = acc.Id,
            Postal_Code__c = acc.BillingPostalCode,
            Status_Code__c = statusCode,
            Error_Message__c = message,
            Occurred_At__c = Datetime.now()
        );
    }
}
