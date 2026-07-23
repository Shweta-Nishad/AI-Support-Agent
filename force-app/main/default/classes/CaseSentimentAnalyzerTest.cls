@isTest
private class CaseSentimentAnalyzerTest {

    @isTest
    static void testNegativeUrgentText() {
        CaseSentimentAnalyzer.Request req = new CaseSentimentAnalyzer.Request();
        req.caseText = 'This is UNACCEPTABLE! I am furious, my order is broken and delayed. I need this fixed immediately!!';

        Test.startTest();
        List<CaseSentimentAnalyzer.Result> results = CaseSentimentAnalyzer.analyze(
            new List<CaseSentimentAnalyzer.Request>{ req }
        );
        Test.stopTest();

        System.assertEquals(1, results.size());
        CaseSentimentAnalyzer.Result res = results[0];
        System.assertEquals('Negative', res.sentiment);
        System.assertEquals(true, res.needsEscalation);
        System.assert(res.urgency >= 3, 'Expected urgency to be at least 3, got ' + res.urgency);
        System.assert(
            res.aiPriority == 'High' || res.aiPriority == 'Critical',
            'Expected High or Critical priority, got ' + res.aiPriority
        );
    }

    @isTest
    static void testPositiveText() {
        CaseSentimentAnalyzer.Request req = new CaseSentimentAnalyzer.Request();
        req.caseText = 'Thank you so much, your team was excellent and I am very happy with the resolution!';

        Test.startTest();
        List<CaseSentimentAnalyzer.Result> results = CaseSentimentAnalyzer.analyze(
            new List<CaseSentimentAnalyzer.Request>{ req }
        );
        Test.stopTest();

        CaseSentimentAnalyzer.Result res = results[0];
        System.assertEquals('Positive', res.sentiment);
        System.assertEquals(false, res.needsEscalation);
        System.assertEquals('Low', res.aiPriority);
    }

    @isTest
    static void testNeutralText() {
        CaseSentimentAnalyzer.Request req = new CaseSentimentAnalyzer.Request();
        req.caseText = 'Can you please tell me the status of my order number 4521?';

        Test.startTest();
        List<CaseSentimentAnalyzer.Result> results = CaseSentimentAnalyzer.analyze(
            new List<CaseSentimentAnalyzer.Request>{ req }
        );
        Test.stopTest();

        CaseSentimentAnalyzer.Result res = results[0];
        System.assertEquals('Neutral', res.sentiment);
        System.assertEquals(false, res.needsEscalation);
    }

    @isTest
    static void testBlankText() {
        CaseSentimentAnalyzer.Request req = new CaseSentimentAnalyzer.Request();
        req.caseText = '';

        Test.startTest();
        List<CaseSentimentAnalyzer.Result> results = CaseSentimentAnalyzer.analyze(
            new List<CaseSentimentAnalyzer.Request>{ req }
        );
        Test.stopTest();

        CaseSentimentAnalyzer.Result res = results[0];
        System.assertEquals('Neutral', res.sentiment);
        System.assertEquals(0, res.sentimentScore);
        System.assertEquals(1, res.urgency);
        System.assertEquals(false, res.needsEscalation);
    }

    @isTest
    static void testBulkification() {
        List<CaseSentimentAnalyzer.Request> requests = new List<CaseSentimentAnalyzer.Request>();
        for (Integer i = 0; i < 50; i++) {
            CaseSentimentAnalyzer.Request req = new CaseSentimentAnalyzer.Request();
            req.caseText = (Math.mod(i, 2) == 0)
                ? 'This is terrible and unacceptable, I am furious!'
                : 'Thanks, great support, really happy with this!';
            requests.add(req);
        }

        Test.startTest();
        List<CaseSentimentAnalyzer.Result> results = CaseSentimentAnalyzer.analyze(requests);
        Test.stopTest();

        System.assertEquals(50, results.size());
    }
}
