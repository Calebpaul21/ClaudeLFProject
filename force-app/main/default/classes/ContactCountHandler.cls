/**
 * Keeps Account.Number_of_Contacts__c equal to the number of Contacts whose AccountId is that Account.
 * Runs without sharing and in system mode so the count does not depend on who saves the Contact.
 */
public without sharing class ContactCountHandler {

    /**
     * @param newContacts Trigger.new (null on delete)
     * @param oldMap      Trigger.oldMap (null on insert and undelete)
     */
    public static void updateCounts(List<Contact> newContacts, Map<Id, Contact> oldMap) {
        Set<Id> accountIds = new Set<Id>();

        if (newContacts == null) {
            for (Contact oldContact : oldMap.values()) {
                accountIds.add(oldContact.AccountId);
            }
        } else {
            for (Contact newContact : newContacts) {
                Id oldAccountId = oldMap?.get(newContact.Id)?.AccountId;
                // On update, only a change of Account affects the counts
                if (newContact.AccountId != oldAccountId) {
                    accountIds.add(newContact.AccountId);
                    accountIds.add(oldAccountId);
                }
            }
        }

        accountIds.remove(null);
        if (!accountIds.isEmpty()) {
            recalculate(accountIds);
        }
    }

    private static void recalculate(Set<Id> accountIds) {
        // Aggregate results omit Accounts with no Contacts, so those fall back to 0 below
        Map<Id, Integer> countByAccountId = new Map<Id, Integer>();
        for (AggregateResult result : [
            SELECT AccountId accountId, COUNT(Id) total
            FROM Contact
            WHERE AccountId IN :accountIds
            WITH SYSTEM_MODE
            GROUP BY AccountId
        ]) {
            countByAccountId.put((Id) result.get('accountId'), (Integer) result.get('total'));
        }

        List<Account> accountsToUpdate = new List<Account>();
        for (Account acc : [
            SELECT Id, Number_of_Contacts__c
            FROM Account
            WHERE Id IN :accountIds
            WITH SYSTEM_MODE
        ]) {
            Integer total = countByAccountId.containsKey(acc.Id) ? countByAccountId.get(acc.Id) : 0;
            if (acc.Number_of_Contacts__c != total) {
                acc.Number_of_Contacts__c = total;
                accountsToUpdate.add(acc);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            update as system accountsToUpdate;
        }
    }
}
