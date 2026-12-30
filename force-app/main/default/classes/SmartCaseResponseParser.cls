public with sharing class SmartCaseResponseParser {

    public class Result {
        @InvocableVariable public String caseSummary;
        @InvocableVariable public String issueCategory;
        @InvocableVariable public String customerIntent;
        @InvocableVariable public String customerSentiment;
        @InvocableVariable public String keywords;
        @InvocableVariable public Boolean criticalIncident;
        @InvocableVariable public String recommendedPriority;
        @InvocableVariable public Integer aiConfidence;
        @InvocableVariable public String knowledgeMatches;
        @InvocableVariable public String historicalCaseMatches;
        @InvocableVariable public String recommendedAction;
        @InvocableVariable public Boolean humanReviewRequired;
        @InvocableVariable public String emailSubject;
        @InvocableVariable public String emailBody;
    }

    @InvocableMethod(label='Parse SmartCase AI Response')
    public static List<Result> parseResponse(List<String> responseJson) {

        List<Result> results = new List<Result>();

        if (responseJson == null || responseJson.isEmpty()) {
            return results;
        }

        for (String jsonResponse : responseJson) {
            if (String.isBlank(jsonResponse)) {
                results.add(new Result());
                continue;
            }

            Result result = new Result();

            Map<String, Object> data =
                (Map<String, Object>) JSON.deserializeUntyped(
                    jsonResponse
                );

            result.caseSummary = (String)data.get('CaseSummary');
            result.issueCategory = (String)data.get('IssueCategory');
            result.customerIntent = (String)data.get('CustomerIntent');
            result.customerSentiment = (String)data.get('CustomerSentiment');
            result.keywords = (String)data.get('Keywords');
            result.criticalIncident = (Boolean)data.get('CriticalIncident');
            result.recommendedPriority = (String)data.get('RecommendedPriority');
            Object confidenceValue = data.get('AIConfidence');
            result.aiConfidence = confidenceValue == null
                ? null
                : Integer.valueOf(String.valueOf(confidenceValue));
            result.knowledgeMatches = (String)data.get('KnowledgeMatches');
            result.historicalCaseMatches = (String)data.get('HistoricalCaseMatches');
            result.recommendedAction = (String)data.get('RecommendedAction');
            result.humanReviewRequired = (Boolean)data.get('HumanReviewRequired');
            result.emailSubject = (String)data.get('EmailSubject');
            result.emailBody = (String)data.get('EmailBody');

            results.add(result);
        }

        return results;
    }
}