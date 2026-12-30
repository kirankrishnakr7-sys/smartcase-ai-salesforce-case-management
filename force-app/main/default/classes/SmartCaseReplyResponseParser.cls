public with sharing class SmartCaseReplyResponseParser {

    public class Response {
        @InvocableVariable
        public String replyClassification;

        @InvocableVariable
        public String replySummary;

        @InvocableVariable
        public String customerSentiment;

        @InvocableVariable
        public Boolean issueResolved;

        @InvocableVariable
        public String additionalInformation;

        @InvocableVariable
        public String recommendedAction;

        @InvocableVariable
        public Boolean humanReviewRequired;
    }

    @InvocableMethod(label='Parse SmartCase Reply AI Response')
    public static List<Response> parse(List<String> responseJson) {

        List<Response> results = new List<Response>();

        if (responseJson == null || responseJson.isEmpty()) {
            return results;
        }

        for (String jsonResponse : responseJson) {
            if (String.isBlank(jsonResponse)) {
                Response emptyResponse = new Response();
                emptyResponse.issueResolved = false;
                emptyResponse.humanReviewRequired = true;
                results.add(emptyResponse);
                continue;
            }

            Map<String, Object> data =
                (Map<String, Object>) JSON.deserializeUntyped(
                    jsonResponse
                );

            Response res = new Response();

            res.replyClassification =
                (String) data.get('ReplyClassification');

            res.replySummary =
                (String) data.get('ReplySummary');

            res.customerSentiment =
                (String) data.get('CustomerSentiment');

            res.issueResolved =
                data.get('IssueResolved') == null
                ? false
                : (Boolean) data.get('IssueResolved');

            res.additionalInformation =
                (String) data.get('AdditionalInformation');

            res.recommendedAction =
                (String) data.get('RecommendedAction');

            res.humanReviewRequired =
                data.get('HumanReviewRequired') == null
                ? true
                : (Boolean) data.get('HumanReviewRequired');

            results.add(res);
        }

        return results;
    }
}