/**
 * @author Uddeshya Patidar
 * @Date 2026-12-14
 * @group Integration
 * @description Handles Account after insert/update events to enqueue background postal code lookups.
 * @see PostalCodeLookupJob
 */
public with sharing class AccountTriggerHandler {

    public static Boolean isUpdatingFromLookup = false;

    /**
     * @description Enqueues PostalCodeLookupJob for Accounts whose BillingPostalCode was set or changed.
     * @param newAccounts Newly inserted or updated Account records.
     * @param oldMap Map of prior Account values on update (null on insert).
     */
    public static void handleAfterSave(List<Account> newAccounts, Map<Id, Account> oldMap) {
        if (isUpdatingFromLookup) {
            return;
        }

        Set<Id> accountIds = new Set<Id>();
        for (Account acc : newAccounts) {
            if (String.isBlank(acc.BillingPostalCode)) {
                continue;
            }
            if (oldMap == null || acc.BillingPostalCode != oldMap.get(acc.Id).BillingPostalCode) {
                accountIds.add(acc.Id);
            }
        }

        if (!accountIds.isEmpty() && Limits.getQueueableJobs() < Limits.getLimitQueueableJobs()) {
            System.enqueueJob(new PostalCodeLookupJob(accountIds));
        }
    }
}
