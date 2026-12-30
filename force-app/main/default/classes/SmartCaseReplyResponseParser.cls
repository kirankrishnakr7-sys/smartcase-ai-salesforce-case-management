public with sharing class SmartCaseReplyResponseParser {

    public class Request {
        @InvocableVariable(required=true)
        public String responseJson;
    }

    public class Response {
        @InvocableVariable public String replyClassification;
        @InvocableVariable public String replySummary;
        @InvocableVariable public String customerSentiment;
        @InvocableVariable public Boolean issueResolved;
        @InvocableVariable public String additionalInformation;
        @InvocableVariable public String recommendedAction;
        @InvocableVariable public Boolean humanReviewRequired;
    }

    @InvocableMethod(label='Parse SmartCase Reply AI Response')
    public static List<Response> parse(List<Request> requests) {
        List<Response> results = new List<Response>();

        if (requests == null || requests.isEmpty()) {
            return results;
        }

        for (Request request : requests) {
            Response response = new Response();

            if (request == null || String.isBlank(request.responseJson)) {
                response.issueResolved = false;
                response.humanReviewRequired = true;
                results.add(response);
                continue;
            }

            Map<String, Object> data =
                (Map<String, Object>) JSON.deserializeUntyped(request.responseJson);

            response.replyClassification = (String)data.get('ReplyClassification');
            response.replySummary = (String)data.get('ReplySummary');
            response.customerSentiment = (String)data.get('CustomerSentiment');
            response.issueResolved = data.get('IssueResolved') == null
                ? false
                : (Boolean)data.get('IssueResolved');
            response.additionalInformation = (String)data.get('AdditionalInformation');
            response.recommendedAction = (String)data.get('RecommendedAction');
            response.humanReviewRequired = data.get('HumanReviewRequired') == null
                ? true
                : (Boolean)data.get('HumanReviewRequired');

            results.add(response);
        }

        return results;
    }
}