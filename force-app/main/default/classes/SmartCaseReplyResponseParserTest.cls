@IsTest
private class SmartCaseReplyResponseParserTest {
    @IsTest static void parsesReply() {
        SmartCaseReplyResponseParser.Request req = new SmartCaseReplyResponseParser.Request();
        req.responseJson = '{"ReplyClassification":"Unresolved","ReplySummary":"Payment still fails","CustomerSentiment":"Negative","IssueResolved":false,"AdditionalInformation":"No reference","RecommendedAction":"Investigate","HumanReviewRequired":true}';
        List<SmartCaseReplyResponseParser.Response> results = SmartCaseReplyResponseParser.parse(new List<SmartCaseReplyResponseParser.Request>{req});
        System.assertEquals('Unresolved', results[0].replyClassification);
        System.assertEquals(false, results[0].issueResolved);
        System.assertEquals(true, results[0].humanReviewRequired);
    }
    @IsTest static void appliesSafeDefaults() {
        SmartCaseReplyResponseParser.Request req = new SmartCaseReplyResponseParser.Request();
        req.responseJson = '{"ReplyClassification":"Unclear"}';
        SmartCaseReplyResponseParser.Response result = SmartCaseReplyResponseParser.parse(new List<SmartCaseReplyResponseParser.Request>{req})[0];
        System.assertEquals(false, result.issueResolved);
        System.assertEquals(true, result.humanReviewRequired);
    }
}
