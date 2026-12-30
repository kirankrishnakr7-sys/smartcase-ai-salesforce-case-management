@IsTest
private class SmartCaseKnowledgeSearchTest {
    @IsTest static void handlesBlankSearchWithoutKnowledgeDml() {
        SmartCaseKnowledgeSearch.SearchRequest req = new SmartCaseKnowledgeSearch.SearchRequest();
        req.searchText = '  ';
        List<SmartCaseKnowledgeSearch.SearchResult> results = SmartCaseKnowledgeSearch.searchArticles(new List<SmartCaseKnowledgeSearch.SearchRequest>{req});
        System.assertEquals(1, results.size());
        System.assertEquals(0, results[0].matchCount);
        System.assertEquals('', results[0].retrievedArticles);
    }
    @IsTest static void handlesNullRequests() {
        System.assertEquals(0, SmartCaseKnowledgeSearch.searchArticles(null).size());
    }
}
