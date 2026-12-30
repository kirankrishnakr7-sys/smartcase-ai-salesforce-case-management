@IsTest
private class SmartCaseHistoricalSearchTest {
    @IsTest static void findsClosedCaseResolution() {
        Case c = new Case(Subject='Payment transaction failed', Status='Closed', Origin='Email', Description='Customer reports payment failure', Resolution__c='Verified gateway transaction and restored payment status.');
        insert c;
        SmartCaseHistoricalSearch.SearchRequest req = new SmartCaseHistoricalSearch.SearchRequest();
        req.searchText = 'payment transaction failed';
        List<SmartCaseHistoricalSearch.SearchResult> results = SmartCaseHistoricalSearch.searchCases(new List<SmartCaseHistoricalSearch.SearchRequest>{req});
        System.assertEquals(1, results.size());
        System.assert(results[0].matchCount > 0, 'Expected the closed Case to match.');
        System.assert(results[0].retrievedCases.contains('Verified gateway transaction'));
    }
    @IsTest static void handlesBlankSearch() {
        SmartCaseHistoricalSearch.SearchRequest req = new SmartCaseHistoricalSearch.SearchRequest();
        req.searchText = '  ';
        System.assertEquals(0, SmartCaseHistoricalSearch.searchCases(new List<SmartCaseHistoricalSearch.SearchRequest>{req})[0].matchCount);
    }
}
