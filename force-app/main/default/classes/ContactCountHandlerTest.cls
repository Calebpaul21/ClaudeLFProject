@IsTest
private class ContactCountHandlerTest {

    private static final Integer BULK_SIZE = 200;
    private static final String ACCOUNT_A = 'Count Test A';
    private static final String ACCOUNT_B = 'Count Test B';

    @TestSetup
    static void setup() {
        insert as system new List<Account>{ new Account(Name = ACCOUNT_A), new Account(Name = ACCOUNT_B) };
    }

    @IsTest
    static void countsInsertedContacts() {
        Test.startTest();
        insertContacts(ACCOUNT_A, 3);
        Test.stopTest();

        assertCount(ACCOUNT_A, 3, 'Insert should count every new Contact');
    }

    @IsTest
    static void updatesBothAccountsWhenContactMoves() {
        List<Contact> contacts = insertContacts(ACCOUNT_A, 3);

        Test.startTest();
        contacts[0].AccountId = getAccount(ACCOUNT_B).Id;
        update as system contacts[0];
        Test.stopTest();

        assertCount(ACCOUNT_A, 2, 'Move should lower the old Account count');
        assertCount(ACCOUNT_B, 1, 'Move should raise the new Account count');
    }

    @IsTest
    static void lowersCountToZeroAsContactsAreDeleted() {
        List<Contact> contacts = insertContacts(ACCOUNT_A, 3);

        Test.startTest();
        delete as system contacts.remove(0);
        assertCount(ACCOUNT_A, 2, 'Deleting one Contact should lower the count by one');

        delete as system contacts;
        Test.stopTest();

        assertCount(ACCOUNT_A, 0, 'Deleting the remaining Contacts should reset the count to zero');
    }

    @IsTest
    static void restoresCountWhenContactsAreUndeleted() {
        List<Contact> contacts = insertContacts(ACCOUNT_A, 2);
        delete as system contacts;
        assertCount(ACCOUNT_A, 0, 'Count should be zero before the undelete');

        Test.startTest();
        undelete as system contacts;
        Test.stopTest();

        assertCount(ACCOUNT_A, 2, 'Undelete should restore the count');
    }

    @IsTest
    static void countsBulkInsertAndMove() {
        List<Contact> contacts = insertContacts(ACCOUNT_A, BULK_SIZE);
        assertCount(ACCOUNT_A, BULK_SIZE, 'Bulk insert should count every Contact');

        Id accountBId = getAccount(ACCOUNT_B).Id;
        for (Contact movedContact : contacts) {
            movedContact.AccountId = accountBId;
        }

        Test.startTest();
        update as system contacts;
        Test.stopTest();

        assertCount(ACCOUNT_A, 0, 'Bulk move should empty the old Account');
        assertCount(ACCOUNT_B, BULK_SIZE, 'Bulk move should count every Contact on the new Account');
    }

    private static List<Contact> insertContacts(String accountName, Integer quantity) {
        Id accountId = getAccount(accountName).Id;
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < quantity; i++) {
            contacts.add(
                new Contact(
                    FirstName = 'Count',
                    LastName = 'Test ' + i,
                    Email = 'count.test' + i + '@example.com',
                    AccountId = accountId
                )
            );
        }
        insert as system contacts;
        return contacts;
    }

    private static void assertCount(String accountName, Integer expected, String message) {
        Assert.areEqual(expected, getAccount(accountName).Number_of_Contacts__c, message);
    }

    private static Account getAccount(String name) {
        return [
            SELECT Id, Number_of_Contacts__c
            FROM Account
            WHERE Name = :name
            WITH SYSTEM_MODE
            LIMIT 1
        ];
    }
}
