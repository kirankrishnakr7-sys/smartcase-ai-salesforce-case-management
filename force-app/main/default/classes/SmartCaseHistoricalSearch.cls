public with sharing class SmartCaseHistoricalSearch {

    public class SearchRequest {
        @InvocableVariable(required=true)
        public String searchText;
    }

    public class SearchResult {
        @InvocableVariable
        public Integer matchCount;

        @InvocableVariable
        public String retrievedCases;
    }

    @InvocableMethod(
        label='Search Historical Cases'
        description='Finds similar closed Cases and retrieves their resolutions'
    )
    public static List<SearchResult> searchCases(
        List<SearchRequest> requests
    ) {
        List<SearchResult> results = new List<SearchResult>();

        if (requests == null || requests.isEmpty()) {
            return results;
        }

        for (SearchRequest request : requests) {
            SearchResult result = new SearchResult();
            result.matchCount = 0;
            result.retrievedCases = '';

            results.add(result);

            if (request == null || String.isBlank(request.searchText)) {
                continue;
            }

            Set<String> keywords = new Set<String>();

            for (String word : request.searchText.toLowerCase().split('[^a-z0-9]+')) {
                if (word.length() >= 3) {
                    keywords.add(word);
                }
            }

            if (keywords.isEmpty()) {
                continue;
            }

            List<Case> historicalCases = [
    SELECT Id, CaseNumber, Subject, Description,
           Reason, Type, Priority, Status,
           Resolution__c
    FROM Case
    WHERE IsClosed = true
    ORDER BY ClosedDate DESC
    LIMIT 200
];
            Map<Id, Integer> scores = new Map<Id, Integer>();
            Map<Id, Case> caseMap = new Map<Id, Case>();

            for (Case historicalCase : historicalCases) {
                if (String.isBlank(historicalCase.Resolution__c)) {
    continue;
}
                String searchableText =
                    (historicalCase.Subject == null ? '' : historicalCase.Subject) + ' ' +
                    (historicalCase.Description == null ? '' : historicalCase.Description) + ' ' +
                    (historicalCase.Resolution__c == null ? '' : historicalCase.Resolution__c);

                searchableText = searchableText.toLowerCase();

                Integer score = 0;

                for (String keyword : keywords) {
                    if (searchableText.contains(keyword)) {
                        score++;
                    }
                }

                if (score > 0) {
                    scores.put(historicalCase.Id, score);
                    caseMap.put(historicalCase.Id, historicalCase);
                }
            }

            for (Integer rank = 0; rank < 5; rank++) {

                Id bestId;
                Integer highestScore = 0;

                for (Id caseId : scores.keySet()) {
                    if (scores.get(caseId) > highestScore) {
                        highestScore = scores.get(caseId);
                        bestId = caseId;
                    }
                }

                if (bestId == null) {
                    break;
                }

                Case matchedCase = caseMap.get(bestId);

                result.matchCount++;

                result.retrievedCases +=
                    'Match Rank: ' + result.matchCount + '\n' +
                    'Matched Keywords: ' + highestScore + '\n' +
                    'Case Number: ' + matchedCase.CaseNumber + '\n' +
                    'Subject: ' + matchedCase.Subject + '\n' +
                    'Issue: ' + matchedCase.Description + '\n' +
                    'Resolution: ' + matchedCase.Resolution__c + '\n\n';

                scores.remove(bestId);
            }
        }

        return results;
    }
}