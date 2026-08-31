/**
 * Test class for OpportunityTriggerHandler.
 * Covers insert and update scenarios for Closed Won logic.
 */
@isTest
private class OpportunityTriggerHandlerTest {

    @TestSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
    }

    /**
     * Test: Opportunity inserted as Closed Won -> Account updated to Active Customer.
     */
    @isTest
    static void testInsertClosedWonUpdatesAccount() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        Opportunity opp = new Opportunity(
            Name        = 'Test Opp Insert',
            AccountId   = acc.Id,
            StageName   = 'Closed Won',
            CloseDate   = Date.today()
        );

        Test.startTest();
        insert opp;
        Test.stopTest();

        Account updatedAcc = [SELECT Customer_Status__c FROM Account WHERE Id = :acc.Id];
        System.assertEquals('Active Customer', updatedAcc.Customer_Status__c,
            'Account Customer_Status__c should be Active Customer after inserting a Closed Won Opportunity.');
    }

    /**
     * Test: Opportunity updated to Closed Won -> Account updated to Active Customer.
     */
    @isTest
    static void testUpdateToClosedWonUpdatesAccount() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        Opportunity opp = new Opportunity(
            Name        = 'Test Opp Update',
            AccountId   = acc.Id,
            StageName   = 'Prospecting',
            CloseDate   = Date.today()
        );
        insert opp;

        opp.StageName = 'Closed Won';

        Test.startTest();
        update opp;
        Test.stopTest();

        Account updatedAcc = [SELECT Customer_Status__c FROM Account WHERE Id = :acc.Id];
        System.assertEquals('Active Customer', updatedAcc.Customer_Status__c,
            'Account Customer_Status__c should be Active Customer after updating Opportunity to Closed Won.');
    }

    /**
     * Test: Opportunity updated to a non-Closed Won stage -> Account NOT updated.
     */
    @isTest
    static void testUpdateToNonClosedWonDoesNotUpdateAccount() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        Opportunity opp = new Opportunity(
            Name        = 'Test Opp No Change',
            AccountId   = acc.Id,
            StageName   = 'Prospecting',
            CloseDate   = Date.today()
        );
        insert opp;

        opp.StageName = 'Qualification';

        Test.startTest();
        update opp;
        Test.stopTest();

        Account updatedAcc = [SELECT Customer_Status__c FROM Account WHERE Id = :acc.Id];
        System.assertNotEquals('Active Customer', updatedAcc.Customer_Status__c,
            'Account Customer_Status__c should NOT be Active Customer when Opportunity stage is not Closed Won.');
    }

    /**
     * Test: Bulk - multiple Opportunities on different Accounts, all closing won.
     */
    @isTest
    static void testBulkClosedWonUpdatesMultipleAccounts() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 5; i++) {
            accounts.add(new Account(Name = 'Bulk Account ' + i));
        }
        insert accounts;

        List<Opportunity> opps = new List<Opportunity>();
        for (Account acc : accounts) {
            opps.add(new Opportunity(
                Name      = 'Bulk Opp for ' + acc.Name,
                AccountId = acc.Id,
                StageName = 'Prospecting',
                CloseDate = Date.today()
            ));
        }
        insert opps;

        for (Opportunity opp : opps) {
            opp.StageName = 'Closed Won';
        }

        Test.startTest();
        update opps;
        Test.stopTest();

        Set<Id> accountIds = new Set<Id>();
        for (Account acc : accounts) {
            accountIds.add(acc.Id);
        }
        List<Account> updatedAccounts = [
            SELECT Customer_Status__c
            FROM   Account
            WHERE  Id IN :accountIds
        ];

        for (Account acc : updatedAccounts) {
            System.assertEquals('Active Customer', acc.Customer_Status__c,
                'All bulk Account records should have Customer_Status__c = Active Customer.');
        }
    }
}
