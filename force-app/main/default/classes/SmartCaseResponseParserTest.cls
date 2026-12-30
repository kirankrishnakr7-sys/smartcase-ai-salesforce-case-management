@IsTest
private class SmartCaseResponseParserTest {
    @IsTest static void parsesCompleteResponse() {
        SmartCaseResponseParser.Request req = new SmartCaseResponseParser.Request();
        req.responseJson = '{"CaseSummary":"Payment failed","IssueCategory":"Payment & Billing","CustomerIntent":"Payment Assistance","CustomerSentiment":"Negative","Keywords":"payment, failed","CriticalIncident":false,"RecommendedPriority":"High","AIConfidence":87,"KnowledgeMatches":"Payment article","HistoricalCaseMatches":"Prior case","RecommendedAction":"Investigate","HumanReviewRequired":true,"EmailSubject":"We are reviewing","EmailBody":"Please share the transaction reference."}';
        List<SmartCaseResponseParser.Result> results = SmartCaseResponseParser.parseResponse(new List<SmartCaseResponseParser.Request>{req});
        System.assertEquals(1, results.size());
        System.assertEquals('Payment failed', results[0].caseSummary);
        System.assertEquals(87, results[0].aiConfidence);
        System.assertEquals(true, results[0].humanReviewRequired);
    }
    @IsTest static void handlesMissingConfidenceAndEmptyInput() {
        SmartCaseResponseParser.Request req = new SmartCaseResponseParser.Request();
        req.responseJson = '{"CaseSummary":"Test"}';
        List<SmartCaseResponseParser.Result> results = SmartCaseResponseParser.parseResponse(new List<SmartCaseResponseParser.Request>{req});
        System.assertEquals(null, results[0].aiConfidence);
        System.assertEquals(0, SmartCaseResponseParser.parseResponse(null).size());
    }
}
