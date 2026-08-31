/**
 * Handler class for OpportunityTrigger.
 * Updates Account.Customer_Status__c to 'Active Customer'
 * when an Opportunity is Closed Won.
 */
public with sharing class OpportunityTriggerHandler {

    /**
     * Called after new Opportunities are inserted.
     * Handles the case where an Opportunity is created already in Closed Won stage.
     */
    public void onAfterInsert(List<Opportunity> newOpportunities) {
        List<Opportunity> closedWonOpps = new List<Opportunity>();
        for (Opportunity opp : newOpportunities) {
            if (opp.StageName == 'Closed Won' && opp.AccountId != null) {
                closedWonOpps.add(opp);
            }
        }
        if (!closedWonOpps.isEmpty()) {
            updateAccountCustomerStatus(closedWonOpps);
        }
    }

    /**
     * Called after Opportunities are updated.
     * Only processes Opportunities whose StageName changed to 'Closed Won'.
     */
    public void onAfterUpdate(List<Opportunity> newOpportunities, Map<Id, Opportunity> oldMap) {
        List<Opportunity> closedWonOpps = new List<Opportunity>();
        for (Opportunity opp : newOpportunities) {
            Opportunity oldOpp = oldMap.get(opp.Id);
            Boolean justClosedWon = opp.StageName == 'Closed Won'
                                    && oldOpp.StageName != 'Closed Won'
                                    && opp.AccountId != null;
            if (justClosedWon) {
                closedWonOpps.add(opp);
            }
        }
        if (!closedWonOpps.isEmpty()) {
            updateAccountCustomerStatus(closedWonOpps);
        }
    }

    /**
     * Collects unique Account IDs from the provided Opportunities
     * and updates their Customer_Status__c field to 'Active Customer'.
     */
    private void updateAccountCustomerStatus(List<Opportunity> closedWonOpps) {
        Set<Id> accountIds = new Set<Id>();
        for (Opportunity opp : closedWonOpps) {
            accountIds.add(opp.AccountId);
        }

        List<Account> accountsToUpdate = new List<Account>();
        for (Id accountId : accountIds) {
            Account acc = new Account(
                Id = accountId,
                Customer_Status__c = 'Active Customer'
            );
            accountsToUpdate.add(acc);
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }
}
