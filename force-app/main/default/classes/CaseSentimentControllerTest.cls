@isTest
private class CaseSentimentControllerTest {

    @isTest
    static void testNewCaseCreatedOnNegativeMessage() {
        Test.startTest();
        CaseSentimentController.ChatResponse response = CaseSentimentController.processMessage(
            'This is terrible, my order is broken and I am furious, fix this immediately!',
            null
        );
        Test.stopTest();

        System.assertEquals(true, response.caseCreated);
        System.assertNotEquals(null, response.caseId);
        System.assertEquals('Negative', response.sentiment);

        Case created = [SELECT Id, Needs_Escalation__c, AI_Priority__c FROM Case WHERE Id = :response.caseId];
        System.assertEquals(true, created.Needs_Escalation__c);
    }

    @isTest
    static void testNoCaseCreatedOnPositiveMessage() {
        Test.startTest();
        CaseSentimentController.ChatResponse response = CaseSentimentController.processMessage(
            'Thanks so much, great service, really happy!',
            null
        );
        Test.stopTest();

        System.assertEquals(false, response.caseCreated);
        System.assertEquals(null, response.caseId);
    }

    @isTest
    static void testFollowUpAppendsToExistingCase() {
        Case existing = new Case(Subject = 'Initial issue', Description = 'Original message', Origin = 'AI Chat');
        insert existing;

        Test.startTest();
        CaseSentimentController.ChatResponse response = CaseSentimentController.processMessage(
            'Still waiting on a response, please help.',
            existing.Id
        );
        Test.stopTest();

        System.assertEquals(existing.Id, response.caseId);
        Case updated = [SELECT Description FROM Case WHERE Id = :existing.Id];
        System.assert(updated.Description.contains('Follow-up'));
    }

    @isTest
    static void testBlankMessageThrows() {
        Boolean threw = false;
        try {
            CaseSentimentController.processMessage('', null);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assertEquals(true, threw);
    }

    @isTest
    static void testGetMyCasesAndStatus() {
        Contact con = new Contact(LastName = 'Test Contact');
        insert con;

        Case c = new Case(Subject = 'Test case', ContactId = con.Id, Origin = 'AI Chat');
        insert c;

        Test.startTest();
        List<Case> cases = CaseSentimentController.getMyCases(con.Id);
        Case status = CaseSentimentController.getCaseStatus(c.Id);
        Test.stopTest();

        System.assertEquals(1, cases.size());
        System.assertEquals(c.Id, status.Id);
    }
}
