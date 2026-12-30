public with sharing class SmartCaseKnowledgeSearch {

    public class SearchRequest {
        @InvocableVariable(required=true)
        public String searchText;
    }

    public class SearchResult {
        @InvocableVariable
        public Integer matchCount;

        @InvocableVariable
        public String retrievedArticles;
    }

    @InvocableMethod(
        label='Search Knowledge Articles'
        description='Finds relevant published Knowledge Articles and retrieves resolution steps'
    )
    public static List<SearchResult> searchArticles(
        List<SearchRequest> requests
    ) {
        List<SearchResult> results = new List<SearchResult>();

        if (requests == null || requests.isEmpty()) {
            return results;
        }

        Set<String> allKeywords = new Set<String>();
        List<Set<String>> requestKeywords = new List<Set<String>>();

        // Extract keywords from each request.
        for (SearchRequest request : requests) {

            SearchResult result = new SearchResult();
            result.matchCount = 0;
            result.retrievedArticles = '';
            results.add(result);

            Set<String> keywords = new Set<String>();

            if (request != null && !String.isBlank(request.searchText)) {

                for (String word :
                    request.searchText.toLowerCase().split('[^a-z0-9]+')) {

                    if (word.length() >= 3) {
                        keywords.add(word);
                        allKeywords.add(word);
                    }
                }
            }

            requestKeywords.add(keywords);
        }

        if (allKeywords.isEmpty()) {
            return results;
        }

        // Build Knowledge search conditions.
        List<String> conditions = new List<String>();
        Integer keywordLimit = 20;
        Integer count = 0;

        for (String keyword : allKeywords) {

            if (count >= keywordLimit) {
                break;
            }

            String safeKeyword =
                String.escapeSingleQuotes(keyword);

            conditions.add(
                '(Title LIKE \'%' + safeKeyword +
                '%\' OR Keywords__c LIKE \'%' +
                safeKeyword + '%\')'
            );

            count++;
        }

        String query =
            'SELECT Id, Title, Summary, ArticleNumber, ' +
            'Issue_Category__c, Keywords__c, Resolution_Steps__c ' +
            'FROM Knowledge__kav ' +
            'WHERE PublishStatus = \'Online\' ' +
            'AND (' + String.join(conditions, ' OR ') + ') ' +
            'LIMIT 200';

        List<Knowledge__kav> articles = Database.query(query);

        // Rank matching articles separately for each request.
        for (Integer i = 0; i < requestKeywords.size(); i++) {

            Map<Id, Integer> articleScores = new Map<Id, Integer>();
            Map<Id, Knowledge__kav> articleMap =
                new Map<Id, Knowledge__kav>();

            for (Knowledge__kav article : articles) {

                String searchableText =
                    (article.Title == null ? '' : article.Title) + ' ' +
                    (article.Keywords__c == null ? '' : article.Keywords__c);

                searchableText = searchableText.toLowerCase();

                Integer score = 0;

                for (String keyword : requestKeywords[i]) {
                    if (searchableText.contains(keyword)) {
                        score++;
                    }
                }

                if (score > 0) {
                    articleScores.put(article.Id, score);
                    articleMap.put(article.Id, article);
                }
            }

            // Select the five highest-scoring articles.
            for (Integer rank = 0; rank < 5; rank++) {

                Id bestArticleId;
                Integer highestScore = 0;

                for (Id articleId : articleScores.keySet()) {

                    if (articleScores.get(articleId) > highestScore) {
                        highestScore = articleScores.get(articleId);
                        bestArticleId = articleId;
                    }
                }

                if (bestArticleId == null) {
                    break;
                }

                Knowledge__kav article = articleMap.get(bestArticleId);

                results[i].matchCount++;

                results[i].retrievedArticles +=
                    'Match Rank: ' + results[i].matchCount + '\n' +
                    'Matched Keywords: ' + highestScore + '\n' +
                    'Knowledge Article ID: ' + article.Id + '\n' +
                    'Title: ' + article.Title + '\n' +
                    'Article Number: ' + article.ArticleNumber + '\n' +
                    'Issue Category: ' + article.Issue_Category__c + '\n' +
                    'Summary: ' + article.Summary + '\n' +
                    'Keywords: ' + article.Keywords__c + '\n' +
                    'Resolution Steps: ' + article.Resolution_Steps__c +
                    '\n\n';

                // Prevent selecting the same article again.
                articleScores.remove(bestArticleId);
            }
        }

        return results;
    }
}